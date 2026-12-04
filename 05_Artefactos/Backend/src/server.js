const express = require('express');
const cors = require('cors');
const db = require('./db');

const app = express();
const PORT = 3000;
const {authRouter, exigirSessao} = require('./auth');
const veiculosRouter = require('./veiculos');
const percursosRouter = require('./percursos');
const { randomBytes, createHash } = require('node:crypto');



app.use(cors());
app.use(express.json());
app.use('/api/auth', authRouter);
app.use('/api/veiculos', veiculosRouter);
app.use('/api/passeios', percursosRouter);

app.get('/api/health',(req, res) => {
    res.json({
        status: 'ok',
        mensagem: 'API RideSync a funcionar!',
    });
});


app.get(
    '/api/passeios',
    (req, res, next) => {
        if (!req.headers.authorization) return next();
        return exigirSessao(req, res, next)
    },
    async (req, res) => {
        try {
            const [passeiosBD] = await db.execute(`
                SELECT
                    p.pas_id AS id,
                    p.pas_uti_id AS organizadorId,
                    p.pas_nome AS nome,
                    COALESCE(p.pas_descricao, '') AS descricao,
                    p.pas_partida AS partida,
                    p.pas_destino AS destino,
                    p.pas_data_hora AS data,
                    p.pas_limite_participantes AS limiteParticipantes,
                    p.pas_estado AS estado,
                    (minha.ins_id IS NOT NULL) AS inscrito,
                    v.vei_id AS veiculoId,
                    v.vei_tipo AS veiculoTipo,
                    v.vei_marca AS veiculoMarca,
                    v.vei_modelo AS veiculoModelo,
                    v.vei_matricula AS veiculoMatricula,
                    (
                        SELECT COUNT(*)
                        FROM inscricao i
                        WHERE i.ins_pas_id = p.pas_id
                          AND i.ins_estado = 'confirmada'
                    ) AS participantes
                FROM passeio p
                LEFT JOIN inscricao minha
                    ON minha.ins_pas_id = p.pas_id
                   AND minha.ins_uti_id = ?
                   AND minha.ins_estado = 'confirmada'
                LEFT JOIN veiculo v
                    ON v.vei_id = minha.ins_vei_id
                    AND v.vei_uti_id = minha.ins_uti_id
                ORDER BY p.pas_data_hora ASC
            `, [req.utilizadorId ?? null]);

            return res.set('Cache-Control', 'private, no-store').json(passeiosBD);
        } catch (erro) {
            console.error('Erro ao listar passeios:', erro.message);
            return res.status(500).json({
                mensagem: 'Não foi possivel carregar os passeios.',
            });
        }
    },
);

app.patch('/api/passeios/:id/estado', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);
    const {estado} = req.body ?? {}

    if(!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({
            mensagem: 'Passeio inválido.',
        });
    }

    if(estado !== 'emCurso' && estado !== 'terminado') {
        return res.status(400).json({
            mensagem: 'Estado inválido',
        });
    }

    try{
        const estadoAnterior =
            estado === 'emCurso' ? 'agendado' : 'emCurso';

        const sql = estado === 'emCurso'
            ? `UPDATE passeio
                SET pas_estado = ?, pas_data_inicio = CURRENT_TIMESTAMP
                WHERE pas_id = ?
                  AND pas_uti_id = ?
                  AND pas_estado = ?`
            : `UPDATE passeio
               SET pas_estado = ?, pas_data_fim = CURRENT_TIMESTAMP
               WHERE pas_id = ?
                 AND pas_uti_id = ?
                 AND pas_estado = ?`;

        const [resultado] = await db.execute(sql, [
            estado,
            id,
            req.utilizadorId,
            estadoAnterior,
        ]);

        if (resultado.affectedRows === 1) {
            return res.json({id, estado});
        }

        const [passeios] = await db.execute(
            `SELECT
                pas_uti_id AS organizadorId,
                pas_estado AS estado
            FROM passeio
            WHERE pas_id = ?`,
            [id],
        );

        if (passeios.length === 0) {
            return res.status(404).json({
                mensagem: 'O passeio já não existe.',
            });
        }

        const passeio =passeios[0];

        if (passeio.organizadorId !== req.utilizadorId) {
            return res.status(403).json({
                mensagem: 'Só o organizador pode alterar o estado.',
            });
        }

        if (passeio.estado === estado) {
            return res.json({id, estado});
        }

        return res.status(409).json({
            mensagem:
                'O passeio já não pode permite esta alteração. Atualiza a lista.',
        });
    } catch (erro) {
        console.error('Erro ao alterar estado:', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possivel atualizar o passeio.',
        });
    }
});

app.get('/api/perfil/estatisticas',exigirSessao, async (req, res) => {
    try{
        const [linhas] = await db.execute(
            `SELECT
                COUNT(*) AS passeiosTerminados,
                COALESCE(SUM(p.pas_distancia_km), 0) AS distanciaKm,
                COUNT(p.pas_distancia_km) AS passeiosComDistancia
             FROM passeio p
             WHERE p.pas_estado = 'terminado'
               AND (
               p.pas_uti_id = ?
               OR EXISTS (
                   SELECT 1
                   FROM inscricao i
                   WHERE i.ins_pas_id = p.pas_id
                   AND i.ins_uti_id = ?
                   AND i.ins_estado = 'confirmada'
                )
            )`,
            [req.utilizadorId, req.utilizadorId],
        );

        const linha = linhas[0];

        const total = Number(linha.passeiosTerminados);
        const comDistancia = Number(linha.passeiosComDistancia);

        return res.json({
            passeiosTerminados : total,
            distanciaKm: Number(linha.distanciaKm),
            passeiosComDistancia: comDistancia,
            passeiosSemDistancia: total - comDistancia,
        });
    } catch (erro) {
        console.error('Erro ao carregar estatísticas:', erro);

        return res.status(500).json({
            mensagem: 'Não foi possivel carregar as estatísticas.',
        });
    }
});

app.put('/api/passeios/:id/inscricao', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);
    const { veiculoId } = req.body ?? {};
    const cancelar = veiculoId === null;
    const utilizadorId = req.utilizadorId;

    if(
        !Number.isSafeInteger(id) ||
        id < 1 ||
        (!cancelar && (!Number.isSafeInteger(veiculoId) || veiculoId < 1))
    ) {
        return res.status(400).json({
            mensagem: 'Passeio ou veiculo inválido.',
        });
    }

    let ligacao;
    let concluida = false;

    try {
        ligacao = await db.getConnection();
        await ligacao.beginTransaction();

        const [[passeio]] = await ligacao.execute(
            `SELECT pas_estado, pas_uti_id, pas_limite_participantes
            FROM passeio
            WHERE pas_id = ?
            FOR UPDATE`,
            [id],
        );

        if (!passeio) {
            return res.status(404).json({
                mensagem: 'O passeio já não existe.',
            });
        }

        if (passeio.pas_estado !== 'agendado') {
            return res.status(409).json({
                mensagem: 'As inscrições estão encerradas.',
            });
        }

        if (passeio.pas_uti_id === utilizadorId) {
            return res.status(403).json({
                mensagem: 'A inscrição do organizador é automática.',
            });
        }

        const [[contagem]] = await ligacao.execute(
            `SELECT COUNT(*) AS total,
                    COALESCE(SUM(ins_uti_id = ?), 0) AS jaInscrito
             FROM inscricao
             WHERE ins_pas_id = ? AND ins_estado = 'confirmada'`,
             [utilizadorId, id],
        );

        let participantes = Number(contagem.total);
        const jaInscrito = Number(contagem.jaInscrito) > 0;

        if (cancelar) {
            await ligacao.execute(
                `UPDATE inscricao
                 SET ins_estado = 'cancelada'
                 WHERE ins_pas_id = ? AND ins_uti_id = ?
                   AND ins_estado = 'confirmada'`,
                [id, utilizadorId],
            );

            if (jaInscrito) participantes--;
        } else {
            if(!jaInscrito && participantes >= passeio.pas_limite_participantes) {
                return res.status(409).json({
                    mensagem: 'O passeio está lotado.',
                });
            }

            const [[veiculo]] = await ligacao.execute(
                `SELECT vei_id
                 FROM veiculo
                 WHERE vei_id = ? AND vei_uti_id = ?`,
                 [veiculoId, utilizadorId],
            );

            if(!veiculo) {
                return res.status(400).json({
                    mensagem: 'Escolhe um veiculo da tua Garagem.',
                });
            }
            
            await ligacao.execute(
                `INSERT INTO inscricao
                    (ins_uti_id, ins_pas_id, ins_vei_id, ins_estado)
                 VALUES (?, ?, ?, 'confirmada')
                 ON DUPLICATE KEY UPDATE
                    ins_vei_id = ?, ins_estado = 'confirmada'`,
                    [utilizadorId, id, veiculoId, veiculoId],
            );
            
            if(!jaInscrito) participantes++;
        }

        await ligacao.commit();
        concluida = true;

        return res.json({
            inscrito: !cancelar,
            participantes,
        });
    } catch (erro) {
        console.error('Erro ao alterar inscrição: ', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possivel guardar a inscrição.',
        });
    } finally {
        if (ligacao) {
            try {
                if (!concluida) await ligacao.rollback();
            } catch (erro) {
                console.error('Erro ao reverter a inscrição', erro.message);
            } finally {
                ligacao.release();
            }
        }
    }
});

function hashconvite(codigo) {
    return createHash('sha256').update(codigo).digest('hex');
}

app.post('/api/passeios/:id/convite', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);

    if (!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({mensagem: 'Passeio inválido.' });
    }

    try {
        const codigo = randomBytes(16).toString('hex');

        const [resultado] = await db.execute(
            `UPDATE passeio
             SET pas_convite_hash = ?
             WHERE pas_id = ?
               AND pas_uti_id = ?
               AND pas_estado = 'agendado'`,
            [hashconvite(codigo), id, req.utilizadorId],
        );

        if (resultado.affectedRows === 0) {
            return res.status(409).json({
                mensagem: 'Só o organizador pode gerar o QR de um passeio agendado.',
            });
        }

        return res.json({codigo});
    } catch (erro) {
        console.error('Erro ao gerar convite:', erro.message);
        return res.status(500).json({mensagem: 'Não foi possivel gerar o convite.' });
    }
});

app.post('/api/convites/abrir', exigirSessao, async (req, res) => {
    const { codigo } = req.body ?? {};

    if (typeof codigo !== 'string' || !/^[a-f0-9]{32}$/.test(codigo)) {
        return res.status(400).json({mensagem: 'Codigo de convite inválido.' });
    }

    try {
        const[[passeio]] = await db.execute(
            `SELECT pas_id AS id
             FROM passeio
             WHERE pas_convite_hash = ?
               AND pas_estado = 'agendado'`,
            [hashconvite(codigo)],
        );

        if (!passeio) {
            return res.status(404).json({
                mensagem: 'Este convite já não está disponivel.',
            });
        }

        return res.json({ passeioId: passeio.id });
    } catch (erro) {
        console.error('Erro ao abrir convite:', erro.message);
        return res.status(500).json({ mensagem: 'Não fpo possivel abrir o convite.' });
    }
})

app.listen(PORT, '0.0.0.0',() =>{
    console.log(`Api RideSync disponivel em http://localhost:${PORT}`);
});


app.post('/api/passeios', exigirSessao,async (req, res) => {
    const {
        nome,
        descricao = '',
        partida,
        destino,
        data, 
        limiteParticipantes,
    } = req.body ?? {};
    
    const camposObrigatorios = [nome, partida, destino];

    if(camposObrigatorios.some(
        valor => typeof valor !== 'string' || !valor.trim()
    )) {
        return res.status(400).json({
            mensagem: 'Preenche o nome, a partida e o destino.',
        });
    }

    if (
        nome.trim().length > 60 ||
        partida.trim().length > 80 ||
        destino.trim().length > 80
    ) {
        return res.status(400).json({
            mensagem:
                'O nome pode ter até 60 carateres e os locais até 80.',
        });
    }

    if(typeof descricao !== 'string' || descricao.length > 500) {
        return res.status(400).json({
            mensagem: 'A descrição deve ter até 500 carateres.',
        });
    }
    
    const dataHora = typeof data === 'string'
        ? new Date(data)
        : new Date(NaN);
    if(
        Number.isNaN(dataHora.getTime()) ||
        dataHora.getTime() <= Date.now()
    ) {
        return res.status(400).json({
            mensagem: 'Escolhe uma data e hora futuras',
        });
    }

    if (
        !Number.isInteger(limiteParticipantes) ||
        limiteParticipantes < 1
    ) {
        return res.status(400).json({
            mensagem: 'O limite de participantes deve ser pelo menos 1.',
        });
    }

    const organizadorId = req.utilizadorId;
    
    let ligacao;
    
    try {
        ligacao = await db.getConnection();
        await ligacao.beginTransaction();

        const [utilizadores] = await ligacao.execute(
            'SELECT uti_id FROM utilizador WHERE uti_id = ?',
            [organizadorId],
        );

        if (utilizadores.length === 0) {
            await ligacao.rollback();

            return res.status(500).json({
                mensagem: 'O utilizador não existe na BD.',
            });
        }

        const [resultado] = await ligacao.execute(
            `INSERT INTO passeio (
                pas_uti_id,
                pas_nome,
                pas_descricao,
                pas_partida,
                pas_destino,
                pas_data_hora,
                pas_limite_participantes,
                pas_estado
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
            [
                organizadorId,
                nome.trim(),
                descricao.trim(),
                partida.trim(),
                destino.trim(),
                dataHora,
                limiteParticipantes,
                'agendado',
            ],
        );
        
        const passeioId = resultado.insertId;

        await ligacao.execute(
            `INSERT INTO inscricao(
                ins_uti_id,
                ins_pas_id,
                ins_vei_id,
                ins_estado
            ) VALUES (?, ?, NULL, ?)`,
            [organizadorId, passeioId, 'confirmada'],
        );

        await ligacao.commit();

        return res.status(201).json({
            id: passeioId,
            nome: nome.trim(),
            descricao: descricao.trim(),
            partida: partida.trim(),
            destino: destino.trim(),
            data: dataHora.toISOString(),
            limiteParticipantes,
            participantes: 1,
            estado: 'agendado',
        });
    } catch (erro) {
        if (ligacao) {
            try {
                await ligacao.rollback();
            } catch (erroRollback) {
                console.error(
                    'Erro ao reverter a transação:',
                    erroRollback.message,
                );
            }
        }

        console.error('Erro ao criar passeio:', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possivel guardar o passeio.',
        });
    } finally {
        if (ligacao) {
            ligacao.release();
        }
    }
});


