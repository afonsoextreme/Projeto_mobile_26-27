const express = require('express');
const db = require('./db');
const { exigirSessao } = require('./auth');

// Montado em /api/passeios (o :id é o id da edição, como nas restantes rotas).
// A sessão é exigida rota a rota porque GET /api/passeios continua público.
const router = express.Router();

const TIPOS_ALERTA = ['avaria', 'ajuda', 'paragem', 'combustivel', 'emergencia'];
const MAX_ALERTAS_ATIVOS_POR_UTILIZADOR = 3;
const INTERVALO_MINIMO_ENVIO_MS = 1500;

const ultimosEnvios = new Map();

/* ------------------------------ utilitários ------------------------------ */

function lerId(valor) {
    const id = Number(valor);
    return Number.isSafeInteger(id) && id > 0 ? id : null;
}

function numeroOuNulo(valor, minimo, maximo) {
    if (valor === undefined || valor === null || valor === '') return null;

    const numero = Number(valor);

    if (!Number.isFinite(numero)) return null;

    return Math.min(maximo, Math.max(minimo, numero));
}

function coordenadasValidas(latitude, longitude) {
    return (
        typeof latitude === 'number' &&
        typeof longitude === 'number' &&
        Number.isFinite(latitude) &&
        Number.isFinite(longitude) &&
        Math.abs(latitude) <= 90 &&
        Math.abs(longitude) <= 180
    );
}

function aNumero(valor) {
    return valor === null || valor === undefined ? null : Number(valor);
}

// Verifica se o utilizador faz parte do grupo da edição (participante
// confirmado ou membro do staff) e devolve o estado atual da edição.
async function obterAcesso(edicaoId, utilizadorId) {
    const [linhas] = await db.execute(
        `SELECT
            e.edi_estado AS estado,
            (
                SELECT t.tpa_nome
                FROM participacao p
                JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
                WHERE p.par_edi_id = e.edi_id
                  AND p.par_uti_id = ?
                  AND p.par_estado = 'confirmada'
                LIMIT 1
            ) AS tipo,
            EXISTS (
                SELECT 1
                FROM staff_edicao se
                JOIN staff s ON s.sta_id = se.sed_sta_id
                WHERE se.sed_edi_id = e.edi_id AND s.sta_uti_id = ?
            ) AS ehStaff
         FROM edicao e
         WHERE e.edi_id = ?`,
        [utilizadorId, utilizadorId, edicaoId],
    );

    if (linhas.length === 0) return { existe: false };

    const linha = linhas[0];
    const tipo = linha.tipo ?? null;
    const ehStaff = Number(linha.ehStaff) === 1;

    return {
        existe: true,
        estado: linha.estado,
        tipo,
        ehStaff,
        participa: tipo !== null || ehStaff,
        ehOrganizador: tipo === 'Organizador',
    };
}

// Middleware: valida o id, a pertença ao grupo e (opcionalmente) o estado.
function exigirGrupo({ emCurso = false } = {}) {
    return async (req, res, next) => {
        const edicaoId = lerId(req.params.id);

        if (edicaoId === null) {
            return res.status(400).json({ mensagem: 'Passeio inválido.' });
        }

        try {
            const acesso = await obterAcesso(edicaoId, req.utilizadorId);

            if (!acesso.existe) {
                return res.status(404).json({
                    mensagem: 'O passeio já não existe.',
                });
            }

            if (!acesso.participa) {
                return res.status(403).json({
                    mensagem: 'Só os participantes do passeio podem ver o grupo.',
                });
            }

            if (emCurso && acesso.estado !== 'emCurso') {
                return res.status(409).json({
                    mensagem: 'O passeio não está em curso.',
                });
            }

            req.edicaoId = edicaoId;
            req.acesso = acesso;
            return next();
        } catch (erro) {
            console.error('Erro ao validar acesso ao grupo:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível validar o acesso ao grupo.',
            });
        }
    };
}

/* ------------------- enviar / parar de partilhar localização ------------------- */

router.put(
    '/:id/localizacao',
    exigirSessao,
    exigirGrupo({ emCurso: true }),
    async (req, res) => {
        const { latitude, longitude, precisao, rumo, velocidade } = req.body ?? {};

        if (!coordenadasValidas(latitude, longitude)) {
            return res.status(400).json({
                mensagem: 'Localização inválida.',
            });
        }

        const chave = `${req.edicaoId}:${req.utilizadorId}`;
        const agora = Date.now();

        if (agora - (ultimosEnvios.get(chave) ?? 0) < INTERVALO_MINIMO_ENVIO_MS) {
            return res.json({ ok: true, ignorado: true });
        }

        ultimosEnvios.set(chave, agora);

        try {
            await db.execute(
                `INSERT INTO localizacao_edicao (
                    loc_edi_id,
                    loc_uti_id,
                    loc_latitude,
                    loc_longitude,
                    loc_precisao,
                    loc_rumo,
                    loc_velocidade
                 ) VALUES (?, ?, ?, ?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE
                    loc_latitude = VALUES(loc_latitude),
                    loc_longitude = VALUES(loc_longitude),
                    loc_precisao = VALUES(loc_precisao),
                    loc_rumo = VALUES(loc_rumo),
                    loc_velocidade = VALUES(loc_velocidade),
                    loc_data_atualizacao = CURRENT_TIMESTAMP`,
                [
                    req.edicaoId,
                    req.utilizadorId,
                    latitude,
                    longitude,
                    numeroOuNulo(precisao, 0, 99999),
                    numeroOuNulo(rumo, 0, 360),
                    numeroOuNulo(velocidade, 0, 400),
                ],
            );

            return res.json({ ok: true });
        } catch (erro) {
            ultimosEnvios.delete(chave);
            console.error('Erro ao guardar localização:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível partilhar a localização.',
            });
        }
    },
);

router.delete(
    '/:id/localizacao',
    exigirSessao,
    exigirGrupo(),
    async (req, res) => {
        try {
            await db.execute(
                `DELETE FROM localizacao_edicao
                 WHERE loc_edi_id = ? AND loc_uti_id = ?`,
                [req.edicaoId, req.utilizadorId],
            );

            ultimosEnvios.delete(`${req.edicaoId}:${req.utilizadorId}`);

            return res.json({ ok: true });
        } catch (erro) {
            console.error('Erro ao parar partilha:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível parar a partilha.',
            });
        }
    },
);

/* ------------------------- estado do grupo (polling) ------------------------- */

router.get(
    '/:id/grupo',
    exigirSessao,
    exigirGrupo(),
    async (req, res) => {
        const { edicaoId, acesso } = req;

        res.set('Cache-Control', 'private, no-store');

        try {
            // Fora de "em curso" nunca se devolvem posições; limpa o que sobrou.
            if (acesso.estado !== 'emCurso') {
                await db.execute(
                    'DELETE FROM localizacao_edicao WHERE loc_edi_id = ?',
                    [edicaoId],
                );

                return res.json({
                    ativo: false,
                    estado: acesso.estado,
                    eu: {
                        id: req.utilizadorId,
                        tipo: acesso.tipo,
                        ehStaff: acesso.ehStaff,
                    },
                    membros: [],
                    alertas: [],
                });
            }

            const [membros] = await db.execute(
                `SELECT
                    u.uti_id AS id,
                    u.uti_nome AS nome,
                    tp.tpa_nome AS tipo,
                    (
                        SELECT GROUP_CONCAT(f.fun_nome ORDER BY f.fun_id SEPARATOR ', ')
                        FROM staff s
                        JOIN staff_edicao se ON se.sed_sta_id = s.sta_id
                        JOIN funcao f ON f.fun_id = se.sed_fun_id
                        WHERE s.sta_uti_id = u.uti_id AND se.sed_edi_id = ?
                    ) AS funcoes,
                    COALESCE(tv.tve_nome, v.vei_tipo) AS veiculoTipo,
                    v.vei_marca AS veiculoMarca,
                    v.vei_modelo AS veiculoModelo,
                    v.vei_cor AS veiculoCor,
                    l.loc_latitude AS latitude,
                    l.loc_longitude AS longitude,
                    l.loc_precisao AS precisao,
                    l.loc_rumo AS rumo,
                    l.loc_velocidade AS velocidade,
                    TIMESTAMPDIFF(SECOND, l.loc_data_atualizacao, NOW()) AS segundos
                 FROM (
                    SELECT par_uti_id AS uti_id
                    FROM participacao
                    WHERE par_edi_id = ? AND par_estado = 'confirmada'
                    UNION
                    SELECT s2.sta_uti_id
                    FROM staff_edicao se2
                    JOIN staff s2 ON s2.sta_id = se2.sed_sta_id
                    WHERE se2.sed_edi_id = ?
                 ) m
                 JOIN utilizador u ON u.uti_id = m.uti_id
                 LEFT JOIN participacao p
                    ON p.par_edi_id = ? AND p.par_uti_id = u.uti_id
                 LEFT JOIN tipo_participacao tp ON tp.tpa_id = p.par_tpa_id
                 LEFT JOIN veiculo v ON v.vei_id = p.par_vei_id
                 LEFT JOIN tipo_veiculo tv ON tv.tve_id = v.vei_tve_id
                 LEFT JOIN localizacao_edicao l
                    ON l.loc_edi_id = ? AND l.loc_uti_id = u.uti_id
                 ORDER BY u.uti_nome ASC`,
                [edicaoId, edicaoId, edicaoId, edicaoId, edicaoId],
            );

            const [alertas] = await db.execute(
                `SELECT
                    a.ale_id AS id,
                    a.ale_uti_id AS utilizadorId,
                    u.uti_nome AS nome,
                    a.ale_tipo AS tipo,
                    a.ale_mensagem AS mensagem,
                    a.ale_latitude AS latitude,
                    a.ale_longitude AS longitude,
                    TIMESTAMPDIFF(SECOND, a.ale_data_criacao, NOW()) AS segundos
                 FROM alerta_edicao a
                 JOIN utilizador u ON u.uti_id = a.ale_uti_id
                 WHERE a.ale_edi_id = ?
                   AND a.ale_data_resolucao IS NULL
                   AND a.ale_data_criacao > DATE_SUB(NOW(), INTERVAL 4 HOUR)
                 ORDER BY a.ale_id DESC
                 LIMIT 20`,
                [edicaoId],
            );

            return res.json({
                ativo: true,
                estado: acesso.estado,
                eu: {
                    id: req.utilizadorId,
                    tipo: acesso.tipo,
                    ehStaff: acesso.ehStaff,
                    ehOrganizador: acesso.ehOrganizador,
                },
                membros: membros.map((m) => {
                    const temLocalizacao =
                        m.latitude !== null && m.longitude !== null;

                    return {
                        id: m.id,
                        nome: m.nome,
                        tipo: m.tipo ?? null,
                        funcoes: m.funcoes
                            ? String(m.funcoes).split(', ').filter(Boolean)
                            : [],
                        veiculo: m.veiculoTipo
                            ? {
                                tipo: m.veiculoTipo,
                                marca: m.veiculoMarca,
                                modelo: m.veiculoModelo,
                                cor: m.veiculoCor,
                            }
                            : null,
                        localizacao: temLocalizacao
                            ? {
                                latitude: Number(m.latitude),
                                longitude: Number(m.longitude),
                                precisao: aNumero(m.precisao),
                                rumo: aNumero(m.rumo),
                                velocidade: aNumero(m.velocidade),
                                segundos: Math.max(0, Number(m.segundos) || 0),
                            }
                            : null,
                    };
                }),
                alertas: alertas.map((a) => ({
                    id: a.id,
                    utilizadorId: a.utilizadorId,
                    nome: a.nome,
                    tipo: a.tipo,
                    mensagem: a.mensagem ?? '',
                    latitude: aNumero(a.latitude),
                    longitude: aNumero(a.longitude),
                    segundos: Math.max(0, Number(a.segundos) || 0),
                })),
            });
        } catch (erro) {
            console.error('Erro ao carregar o grupo:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível carregar o grupo.',
            });
        }
    },
);

/* ------------------------------ alertas do grupo ------------------------------ */

router.post(
    '/:id/alertas',
    exigirSessao,
    exigirGrupo({ emCurso: true }),
    async (req, res) => {
        const { tipo, mensagem, latitude, longitude } = req.body ?? {};

        if (!TIPOS_ALERTA.includes(tipo)) {
            return res.status(400).json({ mensagem: 'Tipo de alerta inválido.' });
        }

        const texto = typeof mensagem === 'string' ? mensagem.trim() : '';

        if (texto.length > 120) {
            return res.status(400).json({
                mensagem: 'A mensagem pode ter no máximo 120 carateres.',
            });
        }

        try {
            const [ativos] = await db.execute(
                `SELECT COUNT(*) AS total
                 FROM alerta_edicao
                 WHERE ale_edi_id = ? AND ale_uti_id = ?
                   AND ale_data_resolucao IS NULL`,
                [req.edicaoId, req.utilizadorId],
            );

            if (Number(ativos[0].total) >= MAX_ALERTAS_ATIVOS_POR_UTILIZADOR) {
                return res.status(429).json({
                    mensagem: 'Já tens alertas ativos. Resolve-os antes de enviar outro.',
                });
            }

            let lat = null;
            let lon = null;

            if (coordenadasValidas(latitude, longitude)) {
                lat = latitude;
                lon = longitude;
            } else {
                // Sem coordenadas no pedido: usa a última posição partilhada.
                const [ultima] = await db.execute(
                    `SELECT loc_latitude AS latitude, loc_longitude AS longitude
                     FROM localizacao_edicao
                     WHERE loc_edi_id = ? AND loc_uti_id = ?`,
                    [req.edicaoId, req.utilizadorId],
                );

                if (ultima.length > 0) {
                    lat = Number(ultima[0].latitude);
                    lon = Number(ultima[0].longitude);
                }
            }

            const [resultado] = await db.execute(
                `INSERT INTO alerta_edicao (
                    ale_edi_id, ale_uti_id, ale_tipo, ale_mensagem,
                    ale_latitude, ale_longitude
                 ) VALUES (?, ?, ?, ?, ?, ?)`,
                [
                    req.edicaoId,
                    req.utilizadorId,
                    tipo,
                    texto === '' ? null : texto,
                    lat,
                    lon,
                ],
            );

            return res.status(201).json({ id: resultado.insertId });
        } catch (erro) {
            console.error('Erro ao criar alerta:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível enviar o alerta.',
            });
        }
    },
);

router.post(
    '/:id/alertas/:alertaId/resolver',
    exigirSessao,
    exigirGrupo(),
    async (req, res) => {
        const alertaId = lerId(req.params.alertaId);

        if (alertaId === null) {
            return res.status(400).json({ mensagem: 'Alerta inválido.' });
        }

        try {
            const [alertas] = await db.execute(
                `SELECT ale_uti_id AS utilizadorId, ale_data_resolucao AS resolucao
                 FROM alerta_edicao
                 WHERE ale_id = ? AND ale_edi_id = ?`,
                [alertaId, req.edicaoId],
            );

            if (alertas.length === 0) {
                return res.status(404).json({ mensagem: 'O alerta já não existe.' });
            }

            const podeResolver =
                alertas[0].utilizadorId === req.utilizadorId ||
                req.acesso.ehOrganizador ||
                req.acesso.ehStaff;

            if (!podeResolver) {
                return res.status(403).json({
                    mensagem: 'Só quem pediu ajuda, o organizador ou o staff podem resolver o alerta.',
                });
            }

            await db.execute(
                `UPDATE alerta_edicao
                 SET ale_data_resolucao = CURRENT_TIMESTAMP,
                     ale_resolvido_por = ?
                 WHERE ale_id = ? AND ale_edi_id = ?
                   AND ale_data_resolucao IS NULL`,
                [req.utilizadorId, alertaId, req.edicaoId],
            );

            return res.json({ ok: true });
        } catch (erro) {
            console.error('Erro ao resolver alerta:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível resolver o alerta.',
            });
        }
    },
);

/* ------------------------- paragens (pontos de interesse) ------------------------- */

router.get(
    '/:id/paragens',
    exigirSessao,
    exigirGrupo(),
    async (req, res) => {
        try {
            const [paragens] = await db.execute(
                `SELECT
                    po.pin_id AS id,
                    po.pin_nome AS nome,
                    po.pin_tipo AS tipo,
                    po.pin_localidade AS localidade,
                    po.pin_latitude AS latitude,
                    po.pin_longitude AS longitude,
                    COALESCE(po.pin_descricao, '') AS descricao,
                    ppi.ppi_ordem AS ordem,
                    ppi.ppi_paragem_min AS paragemMin
                 FROM edicao e
                 JOIN passeio_ponto_interesse ppi ON ppi.ppi_pas_id = e.edi_pas_id
                 JOIN ponto_interesse po ON po.pin_id = ppi.ppi_pin_id
                 WHERE e.edi_id = ?
                 ORDER BY ppi.ppi_ordem ASC`,
                [req.edicaoId],
            );

            res.set('Cache-Control', 'private, max-age=300');

            return res.json(
                paragens.map((p) => ({
                    id: p.id,
                    nome: p.nome,
                    tipo: p.tipo,
                    localidade: p.localidade,
                    latitude: Number(p.latitude),
                    longitude: Number(p.longitude),
                    descricao: p.descricao,
                    ordem: Number(p.ordem),
                    paragemMin: aNumero(p.paragemMin),
                })),
            );
        } catch (erro) {
            console.error('Erro ao carregar paragens:', erro.message);

            return res.status(500).json({
                mensagem: 'Não foi possível carregar as paragens.',
            });
        }
    },
);

module.exports = router;