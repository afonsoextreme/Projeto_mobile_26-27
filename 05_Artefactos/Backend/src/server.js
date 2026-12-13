const express = require('express');
const cors = require('cors');
const db = require('./db');

const app = express();
const PORT = 3000;
const {authRouter, exigirSessao} = require('./auth');
const veiculosRouter = require('./veiculos');
const percursosRouter = require('./percursos');
const { randomBytes, createHash } = require('node:crypto');
const recuperacaoRouter = require('./recuperacao');
const grupoRouter = require('./grupo');


app.use(cors());
app.use(express.json());
app.use('/api/auth', authRouter);
app.use('/api/auth', recuperacaoRouter);
app.use('/api/veiculos', veiculosRouter);
app.use('/api/passeios', percursosRouter);
app.use('/api/passeios', grupoRouter);



app.get('/api/health',(req, res) => {
    res.json({
        status: 'ok',
        mensagem: 'API RideSync a funcionar!',
    });
});


app.get('/api/passeios', (req, res, next) => {
        if (!req.headers.authorization) return next();
        return exigirSessao(req, res, next)
    },
    async (req, res) => {
        try {
            const [passeiosBD] = await db.execute(`
                SELECT
                    e.edi_id AS id,
                    p.pas_id AS percursoId,
                    organizador.par_uti_id AS organizadorId,
                    p.pas_nome AS nome,
                    COALESCE(p.pas_descricao, '') AS descricao,
                    p.pas_partida AS partida,
                    p.pas_destino AS destino,
                    (
                        SELECT pin.pin_nome
                        FROM passeio_ponto_interesse ppi
                        JOIN ponto_interesse pin ON pin.pin_id = ppi.ppi_pin_id
                        WHERE ppi.ppi_pas_id = p.pas_id
                        ORDER BY ppi.ppi_ordem
                        LIMIT 1
                    ) AS checkpointNome,
                    e.edi_data_hora AS data,
                    e.edi_limite_participantes AS limiteParticipantes,
                    e.edi_estado AS estado,
                    (minha.par_id IS NOT NULL) AS inscrito,
                    v.vei_id AS veiculoId,
                    COALESCE(t.tve_nome, v.vei_tipo) AS veiculoTipo,
                    v.vei_marca AS veiculoMarca,
                    v.vei_modelo AS veiculoModelo,
                    v.vei_matricula AS veiculoMatricula,
                    (
                        SELECT COUNT(*)
                        FROM participacao i
                        WHERE i.par_edi_id = e.edi_id
                          AND i.par_estado = 'confirmada'
                    ) AS participantes
                FROM edicao e
                JOIN passeio p ON p.pas_id = e.edi_pas_id
                LEFT JOIN participacao organizador
                    ON organizador.par_edi_id = e.edi_id
                   AND organizador.par_tpa_id = (
                       SELECT tpa_id FROM tipo_participacao WHERE tpa_nome = 'Organizador'
                   )
                   AND organizador.par_estado = 'confirmada'
                LEFT JOIN participacao minha
                    ON minha.par_edi_id = e.edi_id
                   AND minha.par_uti_id = ?
                   AND minha.par_estado = 'confirmada'
                LEFT JOIN veiculo v
                    ON v.vei_id = minha.par_vei_id
                    AND v.vei_uti_id = minha.par_uti_id
                LEFT JOIN tipo_veiculo t ON t.tve_id = v.vei_tve_id
                ORDER BY e.edi_data_hora ASC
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

        const campoData = estado === 'emCurso' ? 'edi_data_inicio' : 'edi_data_fim';

        const [resultado] = await db.execute(
            `UPDATE edicao e
             SET e.edi_estado = ?, e.${campoData} = CURRENT_TIMESTAMP
             WHERE e.edi_id = ? AND e.edi_estado = ?
               AND EXISTS (
                   SELECT 1
                   FROM participacao p
                   JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
                   WHERE p.par_edi_id = e.edi_id AND p.par_uti_id = ?
                     AND p.par_estado = 'confirmada' AND t.tpa_nome = 'Organizador'
               )`,
            [estado, id, estadoAnterior, req.utilizadorId],
        );

        if (resultado.affectedRows === 1) {
            return res.json({id, estado});
        }

        const [passeios] = await db.execute(
            `SELECT
                e.edi_estado AS estado,
                EXISTS (
                    SELECT 1 FROM participacao p
                    JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
                    WHERE p.par_edi_id = e.edi_id AND p.par_uti_id = ?
                      AND p.par_estado = 'confirmada' AND t.tpa_nome = 'Organizador'
                ) AS podeOrganizar
            FROM edicao e
            WHERE e.edi_id = ?`,
            [req.utilizadorId, id],
        );

        if (passeios.length === 0) {
            return res.status(404).json({
                mensagem: 'O passeio já não existe.',
            });
        }

        const passeio =passeios[0];

        if (!Number(passeio.podeOrganizar)) {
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
             FROM edicao e
             JOIN passeio p ON p.pas_id = e.edi_pas_id
             WHERE e.edi_estado = 'terminado'
               AND EXISTS (
                   SELECT 1
                   FROM participacao i
                   WHERE i.par_edi_id = e.edi_id AND i.par_uti_id = ?
                     AND i.par_estado = 'confirmada'
               )`,
            [req.utilizadorId],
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
            `SELECT edi_estado, edi_limite_participantes
            FROM edicao
            WHERE edi_id = ?
            FOR UPDATE`,
            [id],
        );

        if (!passeio) {
            return res.status(404).json({
                mensagem: 'O passeio já não existe.',
            });
        }

        if (passeio.edi_estado !== 'agendado') {
            return res.status(409).json({
                mensagem: 'As inscrições estão encerradas.',
            });
        }

        const [[papelAtual]] = await ligacao.execute(
            `SELECT t.tpa_nome
             FROM participacao p
             JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
             WHERE p.par_edi_id = ? AND p.par_uti_id = ?`,
            [id, utilizadorId],
        );

        if (papelAtual?.tpa_nome === 'Organizador') {
            return res.status(403).json({
                mensagem: 'A inscrição do organizador é automática.',
            });
        }

        const [[contagem]] = await ligacao.execute(
            `SELECT COUNT(*) AS total,
                    COALESCE(SUM(par_uti_id = ?), 0) AS jaInscrito
             FROM participacao
             WHERE par_edi_id = ? AND par_estado = 'confirmada'`,
             [utilizadorId, id],
        );

        let participantes = Number(contagem.total);
        const jaInscrito = Number(contagem.jaInscrito) > 0;

        if (cancelar) {
            await ligacao.execute(
                `UPDATE participacao
                 SET par_estado = 'cancelada'
                 WHERE par_edi_id = ? AND par_uti_id = ?
                   AND par_estado = 'confirmada'`,
                [id, utilizadorId],
            );

            if (jaInscrito) participantes--;
        } else {
            if(!jaInscrito && participantes >= passeio.edi_limite_participantes) {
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
                `INSERT INTO participacao
                    (par_uti_id, par_edi_id, par_vei_id, par_estado, par_tpa_id)
                 VALUES (?, ?, ?, 'confirmada', (
                    SELECT tpa_id FROM tipo_participacao WHERE tpa_nome = 'Participante'
                 ))
                 ON DUPLICATE KEY UPDATE
                    par_vei_id = ?, par_estado = 'confirmada'`,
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

app.get('/api/pontos-interesse', exigirSessao, async (req, res) => {
    try {
        const [pontos] = await db.execute(
            `SELECT pin_id AS id, pin_nome AS nome, pin_localidade AS localidade
               FROM ponto_interesse
              ORDER BY pin_nome, pin_id`,
        );

        return res.json(pontos);
    } catch (erro) {
        console.error('Erro ao listar pontos de interesse:', erro.message);
        return res.status(500).json({
            mensagem: 'Não foi possível carregar os pontos de interesse.',
        });
    }
});

app.put('/api/passeios/:id/estado-rapido', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);
    const estado = req.body?.estado;
    const estados = ['em_andamento', 'vou_parar', 'parado'];

    if (!Number.isSafeInteger(id) || id < 1 || !estados.includes(estado)) {
        return res.status(400).json({ mensagem: 'Passeio ou estado inválido.'})
    }

    const inscricaoAtiva = `
        FROM participacao p
        JOIN edicao e ON e.edi_id = p.par_edi_id
        WHERE e.edi_id = ? AND p.par_uti_id = ?
          AND e.edi_estado = 'emCurso' AND p.par_estado = 'confirmada'
    `;

    try {
        const [resultado] = await db.execute(
            `INSERT INTO estado_rapido_participante (par_id, estado)
             SELECT p.par_id, ? ${inscricaoAtiva}
             ON DUPLICATE KEY UPDATE estado = ?, atualizado_em = CURRENT_TIMESTAMP`,
            [estado, id, req.utilizadorId, estado],
        );

        if (resultado.affectedRows === 0) {
            const [inscricoes] = await db.execute(
                `SELECT p.par_id ${inscricaoAtiva}`,
                [id, req.utilizadorId],
            );

            if (inscricoes.length === 0) {
                return res.status(403).json({
                    mensagem: 'Tens de estar inscrito num passeio em curso.',
                });
            }
        }

        return res.json({ estado });
    } catch (erro) {
        console.error('Erro ao guardar estado rápido:', erro.message);
        return res.status(500).json({mensagem: 'Não foi possivel guardar o estado.'});
    }
});

app.get('/api/passeios/:id/estados-rapidos', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);

    if (!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({ mensagem: 'Edição inválida.' });
    }

    try {
        const [estados] = await db.execute(
            `SELECT p.par_id AS participacaoId,
                    u.uti_nome AS nome,
                    er.estado AS estado
               FROM edicao e
               JOIN participacao minha
                 ON minha.par_edi_id = e.edi_id
                AND minha.par_uti_id = ?
                AND minha.par_estado = 'confirmada'
               JOIN participacao p
                 ON p.par_edi_id = e.edi_id
                AND p.par_estado = 'confirmada'
                AND p.par_id <> minha.par_id
               JOIN utilizador u ON u.uti_id = p.par_uti_id
               JOIN estado_rapido_participante er ON er.par_id = p.par_id
              WHERE e.edi_id = ? AND e.edi_estado = 'emCurso'
              ORDER BY er.atualizado_em DESC, p.par_id DESC`,
            [req.utilizadorId, id],
        );

        return res.set('Cache-Control', 'private, no-store').json(estados);
    } catch (erro) {
        console.error('Erro ao consultar estados rápidos:', erro.message);
        return res.status(500).json({
            mensagem: 'Não foi possível consultar os estados do grupo.',
        });
    }
});

app.get('/api/passeios/:id/participantes',exigirSessao, async (req, res) => {
    const id = Number(req.params.id);

    if (!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({ mensagem: 'Passeio inválido.' });
    }

    try {
        const [organizadores] = await db.execute(
            `SELECT p.par_id
             FROM participacao p
             JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
             WHERE p.par_edi_id = ?
               AND p.par_uti_id = ?
               AND p.par_estado = 'confirmada'
               AND t.tpa_nome = 'Organizador'`,
            [id, req.utilizadorId],
        );

        if (organizadores.length === 0) {
            return res.status(403).json({
                mensagem: 'Só o organizador pode consultar a lista de participantes.',
            });
        }

        const [participantes] = await db.execute(
            `SELECT u.uti_nome AS nome, t.tpa_nome AS papel, s.estado AS estadoRapido
             FROM participacao p
             JOIN utilizador u ON u.uti_id = p.par_uti_id
             JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
             LEFT JOIN estado_rapido_participante s ON s.par_id = p.par_id
             WHERE p.par_edi_id = ?
               AND p.par_estado = 'confirmada'
             ORDER BY (t.tpa_nome = 'Organizador') DESC, u.uti_nome, p.par_id`,
            [id],
        );

        return res.set('Cache-Control', 'private, no-store').json(participantes);
    } catch (erro) {
        console.error('Erro ao listar participantes:', erro.message);
        return res.status(500).json({
            mensagem: 'Nâo foi possivel carregar os participantes.',
        });
    }
});

app.post('/api/passeios/:id/convite', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);

    if (!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({mensagem: 'Passeio inválido.' });
    }

    try {
        const codigo = randomBytes(16).toString('hex');

        const [resultado] = await db.execute(
            `UPDATE edicao e
             SET e.edi_convite_hash = ?
             WHERE e.edi_id = ? AND e.edi_estado = 'agendado'
               AND EXISTS (
                   SELECT 1
                   FROM participacao p
                   JOIN tipo_participacao t ON t.tpa_id = p.par_tpa_id
                   WHERE p.par_edi_id = e.edi_id AND p.par_uti_id = ?
                     AND p.par_estado = 'confirmada' AND t.tpa_nome = 'Organizador'
               )`,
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
            `SELECT edi_id AS id
             FROM edicao
             WHERE edi_convite_hash = ?
               AND edi_estado = 'agendado'`,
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

app.post('/api/passeios', exigirSessao,async (req, res) => {
    const {
        nome,
        descricao = '',
        partida,
        destino,
        data, 
        limiteParticipantes,
        percursoId,
        checkpointId,
    } = req.body ?? {};
    
    const repetir = percursoId !== undefined;
    if (checkpointId != null &&
        (repetir || !Number.isSafeInteger(checkpointId) || checkpointId < 1)) {
            return res.status(400).json({ mensagem: 'Checkpoint inválido'});
        }
    if (repetir && (!Number.isSafeInteger(percursoId) || percursoId < 1)) {
        return res.status(400).json({mensagem: 'Percurso inválido.'});
    }

    if (!repetir) {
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
    let concluida = false;

    try {
        ligacao = await db.getConnection();
        await ligacao.beginTransaction();

        const [utilizadores] = await ligacao.execute(
            'SELECT uti_id FROM utilizador WHERE uti_id = ?',
            [organizadorId],
        );

        if (utilizadores.length === 0) {
            return res.status(500).json({
                mensagem: 'O utilizador não existe na BD.',
            });
        }

        let percurso;
        if (repetir) {
            [[percurso]] = await ligacao.execute(
                `SELECT pas_id AS id, pas_uti_id AS proprietarioId, pas_nome AS nome,
                        COALESCE(pas_descricao, '') AS descricao,
                        pas_partida AS partida, pas_destino AS destino
                 FROM passeio WHERE pas_id = ? FOR UPDATE`,
                [percursoId],
            );
            if (!percurso) {
                return res.status(404).json({mensagem: 'O percurso já não existe.'});
            }
            if (percurso.proprietarioId !== organizadorId) {
                return res.status(403).json({mensagem: 'Só o responsável pelo percurso pode repeti-lo.'});
            }
        } else {
            const [novoPercurso] = await ligacao.execute(
                `INSERT INTO passeio (
                    pas_uti_id, pas_nome, pas_descricao, pas_partida, pas_destino,
                    pas_data_hora, pas_limite_participantes
                ) VALUES (?, ?, ?, ?, ?, ?, ?)`,
                [organizadorId, nome.trim(), descricao.trim(), partida.trim(),
                    destino.trim(), dataHora, limiteParticipantes],
            );
            percurso = {
                id: novoPercurso.insertId,
                nome: nome.trim(),
                descricao: descricao.trim(),
                partida: partida.trim(),
                destino: destino.trim(),
            };
        }

        if (checkpointId != null) {
            const [associacao] = await ligacao.execute(
                `INSERT INTO passeio_ponto_interesse (ppi_pas_id, ppi_pin_id, ppi_ordem)
                 SELECT ?, pin_id, 1
                   FROM ponto_interesse
                  WHERE pin_id = ?`,
                [percurso.id, checkpointId],
            );

            if (associacao.affectedRows === 0) {
                return res.status(400).json({
                    mensagem: 'O ponto de interesse já não existe.',
                });
            }
        }

        const [edicao] = await ligacao.execute(
            `INSERT INTO edicao (edi_pas_id, edi_data_hora, edi_limite_participantes)
             VALUES (?, ?, ?)`,
            [percurso.id, dataHora, limiteParticipantes],
        );

        

        await ligacao.execute(
            `INSERT INTO participacao (par_edi_id, par_uti_id, par_tpa_id)
             VALUES (?, ?, (
                 SELECT tpa_id FROM tipo_participacao WHERE tpa_nome = 'Organizador'
             ))`,
            [edicao.insertId, organizadorId],
        );
        await ligacao.commit();
        concluida = true;

        return res.status(201).json({
            id: edicao.insertId,
            percursoId: percurso.id,
            organizadorId,
            nome: percurso.nome,
            descricao: percurso.descricao,
            partida: percurso.partida,
            destino: percurso.destino,
            data: dataHora.toISOString(),
            limiteParticipantes,
            participantes: 1,
            estado: 'agendado',
        });
    } catch (erro) {
        console.error('Erro ao criar passeio:', erro.message);

        return res.status(500).json({
            mensagem: 'Não foi possivel guardar o passeio.',
        });
    } finally {
        if (ligacao) {
            try {
                if (!concluida) await ligacao.rollback();
            } catch (erro) {
                console.error('Erro ao reverter a criação da edição:', erro.message);
            } finally {
                ligacao.release();
            }
        }
    }
});

app.listen(PORT, '0.0.0.0',() =>{
    console.log(`Api RideSync disponivel em http://localhost:${PORT}`);
});