const crypto = require('crypto');
const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('./db');
const {
    enviarEmail,
    emailCodigoRecuperacao,
    emailPasswordAlterada,
} = require('./email');

const router = express.Router();

const VALIDADE_CODIGO_MINUTOS = 15;
const VALIDADE_TOKEN_MINUTOS = 10;
const MAX_TENTATIVAS = 5;
const INTERVALO_REENVIO_SEGUNDOS = 60;

/* ------------------------------ utilitários ------------------------------ */

function emailValido(email) {
    return typeof email === 'string' &&
        email.trim().length <= 60 &&
        /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim());
}

function gerarCodigo() {
    return String(crypto.randomInt(0, 1000000)).padStart(6, '0');
}

function sha256(texto) {
    return crypto.createHash('sha256').update(texto).digest('hex');
}

// Limitador simples em memória (por IP) para travar abusos.
function limitar(maximo, janelaMs) {
    const pedidos = new Map();

    setInterval(() => {
        const agora = Date.now();
        for (const [chave, marcas] of pedidos) {
            const recentes = marcas.filter((m) => agora - m < janelaMs);
            if (recentes.length === 0) pedidos.delete(chave);
            else pedidos.set(chave, recentes);
        }
    }, janelaMs).unref();

    return (req, res, next) => {
        const chave = req.ip ?? 'desconhecido';
        const agora = Date.now();
        const recentes = (pedidos.get(chave) ?? []).filter(
            (m) => agora - m < janelaMs,
        );

        if (recentes.length >= maximo) {
            return res.status(429).json({
                mensagem: 'Demasiados pedidos. Tenta novamente dentro de alguns minutos.',
            });
        }

        recentes.push(agora);
        pedidos.set(chave, recentes);
        return next();
    };
}

const limitador = limitar(20, 10 * 60 * 1000);

function enviarEmailEmSegundoPlano(mensagem) {
    enviarEmail(mensagem).catch((erro) => {
        console.error('Erro ao enviar email:', erro.message);
    });
}

const MENSAGEM_CODIGO_INVALIDO =
    'Código inválido ou expirado. Pede um novo código.';

/* ------------------------- 1) pedir o código por email ------------------------- */

router.post('/esqueci-password', limitador, async (req, res) => {
    const { email } = req.body ?? {};

    if (!emailValido(email)) {
        return res.status(400).json({
            mensagem: 'Introduz um email válido com até 60 caracteres.',
        });
    }

    // Resposta igual exista ou não a conta, para não revelar quem está registado.
    const resposta = {
        mensagem: 'Se existir uma conta com esse email, enviámos-lhe um código.',
        validadeMinutos: VALIDADE_CODIGO_MINUTOS,
    };

    let ligacao;

    try {
        const emailNormalizado = email.trim().toLowerCase();
        const codigo = gerarCodigo();
        const codigoHash = await bcrypt.hash(codigo, 10);

        ligacao = await db.getConnection();
        await ligacao.beginTransaction();

        // O mesmo utilizador só pode ter um pedido de recuperação ativo.
        const [[utilizador]] = await ligacao.execute(
            `SELECT uti_id AS id, uti_nome AS nome, uti_email AS email
             FROM utilizador
             WHERE uti_email = ?
             LIMIT 1
             FOR UPDATE`,
            [emailNormalizado],
        );

        if (!utilizador) {
            await ligacao.rollback();
            return res.json(resposta);
        }

        const [recentes] = await ligacao.execute(
            `SELECT rec_id
             FROM recuperacao_password
             WHERE rec_uti_id = ?
               AND rec_data_criacao > DATE_SUB(NOW(), INTERVAL ${INTERVALO_REENVIO_SEGUNDOS} SECOND)
             LIMIT 1`,
            [utilizador.id],
        );

        if (recentes.length > 0) {
            await ligacao.rollback();
            return res.json(resposta);
        }

        await ligacao.execute(
            `UPDATE recuperacao_password
             SET rec_data_utilizacao = NOW()
             WHERE rec_uti_id = ? AND rec_data_utilizacao IS NULL`,
            [utilizador.id],
        );

        await ligacao.execute(
            `INSERT INTO recuperacao_password (
                rec_uti_id,
                rec_codigo_hash,
                rec_data_expiracao
            ) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ${VALIDADE_CODIGO_MINUTOS} MINUTE))`,
            [utilizador.id, codigoHash],
        );
        await ligacao.commit();

        const mensagem = emailCodigoRecuperacao({
            nome: utilizador.nome,
            codigo,
            validadeMinutos: VALIDADE_CODIGO_MINUTOS,
        });

        enviarEmailEmSegundoPlano({ para: utilizador.email, ...mensagem });

        return res.json(resposta);
    } catch (erro) {
        if (ligacao) {
            try {
                await ligacao.rollback();
            } catch (erroRollback) {
                console.error('Erro ao reverter a recuperação:', erroRollback.message);
            }
        }
        console.error('Erro ao pedir recuperação:', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possível pedir o código. Tenta novamente.',
        });
    } finally {
        if (ligacao) ligacao.release();
    }
});

/* ------------------------- 2) verificar o código ------------------------- */

router.post('/verificar-codigo', limitador, async (req, res) => {
    const { email, codigo } = req.body ?? {};

    if (!emailValido(email) || typeof codigo !== 'string' || !/^\d{6}$/.test(codigo)) {
        return res.status(400).json({
            mensagem: 'Introduz o código de 6 dígitos.',
        });
    }

    try {
        const [linhas] = await db.execute(
            `SELECT r.rec_id AS id, r.rec_codigo_hash AS codigoHash, r.rec_tentativas AS tentativas
             FROM recuperacao_password r
             JOIN utilizador u ON u.uti_id = r.rec_uti_id
             WHERE u.uti_email = ?
               AND r.rec_data_utilizacao IS NULL
               AND r.rec_token_hash IS NULL
               AND r.rec_data_expiracao > NOW()
             ORDER BY r.rec_id DESC
             LIMIT 1`,
            [email.trim().toLowerCase()],
        );

        const pedido = linhas[0];

        if (!pedido || pedido.tentativas >= MAX_TENTATIVAS) {
            return res.status(400).json({ mensagem: MENSAGEM_CODIGO_INVALIDO });
        }

        const correto = await bcrypt.compare(codigo, pedido.codigoHash);

        if (!correto) {
            await db.execute(
                `UPDATE recuperacao_password
                 SET rec_data_utilizacao = CASE
                        WHEN rec_tentativas + 1 >= ? THEN NOW()
                        ELSE rec_data_utilizacao
                     END,
                     rec_tentativas = rec_tentativas + 1
                 WHERE rec_id = ?
                   AND rec_token_hash IS NULL
                   AND rec_data_utilizacao IS NULL
                   AND rec_data_expiracao > NOW()
                   AND rec_tentativas < ?`,
                [MAX_TENTATIVAS, pedido.id, MAX_TENTATIVAS],
            );

            return res.status(400).json({ mensagem: MENSAGEM_CODIGO_INVALIDO });
        }

        const token = crypto.randomBytes(32).toString('hex');

        const [atualizacao] = await db.execute(
            `UPDATE recuperacao_password
             SET rec_token_hash = ?,
                 rec_data_codigo_verificado = NOW(),
                 rec_data_expiracao = DATE_ADD(NOW(), INTERVAL ${VALIDADE_TOKEN_MINUTOS} MINUTE)
             WHERE rec_id = ?
               AND rec_token_hash IS NULL
               AND rec_data_utilizacao IS NULL
               AND rec_data_expiracao > NOW()
               AND rec_tentativas < ?`,
            [sha256(token), pedido.id, MAX_TENTATIVAS],
        );

        if (atualizacao.affectedRows !== 1) {
            return res.status(400).json({ mensagem: MENSAGEM_CODIGO_INVALIDO });
        }

        return res.json({
            token,
            validadeMinutos: VALIDADE_TOKEN_MINUTOS,
        });
    } catch (erro) {
        console.error('Erro ao verificar código:', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possível verificar o código. Tenta novamente.',
        });
    }
});

/* ------------------------- 3) definir a nova palavra-passe ------------------------- */

router.post('/redefinir-password', limitador, async (req, res) => {
    const { token, password } = req.body ?? {};

    if (typeof token !== 'string' || !/^[0-9a-f]{64}$/.test(token)) {
        return res.status(400).json({
            mensagem: 'O pedido expirou. Recomeça a recuperação da palavra-passe.',
        });
    }

    if (typeof password !== 'string' || password.length < 8) {
        return res.status(400).json({
            mensagem: 'A palavra-passe deve ter pelo menos 8 carateres',
        });
    }

    if (Buffer.byteLength(password, 'utf8') > 72) {
        return res.status(400).json({
            mensagem: 'A palavra-passe é demasiado longa. Usa uma mais curta.',
        });
    }

    let ligacao;

    try {
        const tokenHash = sha256(token);
        const [[ativo]] = await db.execute(
            `SELECT rec_uti_id AS utilizadorId
             FROM recuperacao_password
             WHERE rec_token_hash = ?
               AND rec_data_utilizacao IS NULL
               AND rec_data_expiracao > NOW()
             LIMIT 1`,
            [tokenHash],
        );

        if (!ativo) {
            return res.status(400).json({
                mensagem: 'O pedido expirou. Recomeça a recuperação da palavra-passe.',
            });
        }

        const hash = await bcrypt.hash(password, 12);
        ligacao = await db.getConnection();
        await ligacao.beginTransaction();

        // Usa a mesma ordem de bloqueio que a emissão de códigos.
        const [[utilizador]] = await ligacao.execute(
            `SELECT uti_nome AS nome, uti_email AS email
             FROM utilizador WHERE uti_id = ?
             FOR UPDATE`,
            [ativo.utilizadorId],
        );

        const [pedidos] = await ligacao.execute(
            `SELECT rec_id AS id, rec_uti_id AS utilizadorId
             FROM recuperacao_password
             WHERE rec_token_hash = ?
               AND rec_data_utilizacao IS NULL
               AND rec_data_expiracao > NOW()
             LIMIT 1
             FOR UPDATE`,
            [tokenHash],
        );

        const pedido = pedidos[0];

        if (!pedido || !utilizador) {
            await ligacao.rollback();

            return res.status(400).json({
                mensagem: 'O pedido expirou. Recomeça a recuperação da palavra-passe.',
            });
        }

        await ligacao.execute(
            `UPDATE utilizador SET uti_password = ? WHERE uti_id = ?`,
            [hash, pedido.utilizadorId],
        );

        // Fecha este pedido e qualquer outro que ainda estivesse aberto.
        await ligacao.execute(
            `UPDATE recuperacao_password
             SET rec_data_utilizacao = NOW()
             WHERE rec_uti_id = ? AND rec_data_utilizacao IS NULL`,
            [pedido.utilizadorId],
        );

        await ligacao.commit();

        enviarEmailEmSegundoPlano({
            para: utilizador.email,
            ...emailPasswordAlterada({ nome: utilizador.nome }),
        });

        return res.json({
            mensagem: 'Palavra-passe alterada com sucesso.',
            email: utilizador?.email ?? null,
        });
    } catch (erro) {
        if (ligacao) {
            try {
                await ligacao.rollback();
            } catch (erroRollback) {
                console.error('Erro ao reverter a transação:', erroRollback.message);
            }
        }

        console.error('Erro ao redefinir palavra-passe:', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possível alterar a palavra-passe. Tenta novamente.',
        });
    } finally {
        if (ligacao) {
            ligacao.release();
        }
    }
});

module.exports = router;