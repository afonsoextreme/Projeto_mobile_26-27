const express = require('express');
const db = require('./db');
const { exigirSessao } = require('./auth');

const router = express.Router();

const geocodingUrl =
    process.env.GEOCODING_URL ||
    'https://nominatim.openstreetmap.org/search';

const routingUrl =
    process.env.ROUTING_URL ||
    'https://router.project-osrm.org';

const locaisCache = new Map();
const percursosCache = new Map();

let fila = Promise.resolve();
let ultimoPedido = 0;

async function obterJson(url) {
    const resposta = await fetch(url, {
        headers: {
            'User-Agent':
                'RideSync-Prototype/1.0 (https://github.com/afonsoextreme/Projeto_mobile_26-27)',
            Accept: 'application/json',
        },
        signal: AbortSignal.timeout(12000),
    });

    if (!resposta.ok) {
        const detalhe = await resposta.text();
        throw new Error(
            `Serviço de mapas: HTTP ${resposta.status} - ${detalhe}`,
        );
    }

    return resposta.json();
}

function localizarLocal(texto) {
    const chave = texto.trim().toLowerCase();

    const pedido = fila.then(async () => {
        if (locaisCache.has(chave)) {
            return locaisCache.get(chave);
        }

        const espera = Math.max(0, 1100 - (Date.now() - ultimoPedido));
        if (espera > 0) {
            await new Promise(resolve => setTimeout(resolve, espera));
        }

        const url = new URL(geocodingUrl);
        url.searchParams.set('q', texto);
        url.searchParams.set('format', 'jsonv2');
        url.searchParams.set('limit', '1');
        url.searchParams.set('countrycodes', 'pt');

        ultimoPedido = Date.now();
        const resultados = await obterJson(url);

        if (!Array.isArray(resultados) || resultados.length === 0) {
            const erro = new Error(
                `Não foi possível encontrar "${texto}". Usa um local mais específico.`,
            );
            erro.status = 422;
            throw erro;
        }

        const primeiro = resultados[0];
        const local = {
            nome: primeiro.display_name,
            latitude: Number(primeiro.lat),
            longitude: Number(primeiro.lon),
        };

        if (
            !Number.isFinite(local.latitude) ||
            !Number.isFinite(local.longitude)
        ) {
            throw new Error('Coordenadas inválidas recebidas do serviço.');
        }

        locaisCache.set(chave, local);
        return local;
    });

    fila = pedido.catch(() => {});
    return pedido;
}

async function calcularTrajeto(textoPartida, textoDestino) {
    const chave = JSON.stringify([textoPartida, textoDestino]);
    const existente = percursosCache.get(chave);

    if (existente && existente.expira > Date.now()) {
        return existente.dados;
    }

    const partida = await localizarLocal(textoPartida);
    const destino = await localizarLocal(textoDestino);

    const coordenadas =
        `${partida.longitude},${partida.latitude};` +
        `${destino.longitude},${destino.latitude}`;
    
    const url = new URL(`/route/v1/driving/${coordenadas}`, routingUrl);
    url.searchParams.set('overview', 'full');
    url.searchParams.set('geometries', 'geojson');
    url.searchParams.set('steps', 'false');

    const resultado = await obterJson(url);
    const rota = resultado.routes?.[0];

    if (
        resultado.code !== 'Ok' ||
        !Array.isArray(rota?.geometry?.coordinates) ||
        rota.geometry.coordinates.length < 2
    ) {
        const erro = new Error(
            'Não foi possivel encontrar um percurso de carro entre esses locais.',
        );
        erro.status = 422;
        throw erro;
    }

    const dados = {
        partida,
        destino,
        distanciaMetros: rota.distance,
        duracaoSegundos: rota.duration,
        coordenadas: rota.geometry.coordinates,
    };

    percursosCache.set(chave, {
        dados,
        expira: Date.now() + 60 * 60 * 1000,
    });

    return dados;
}

router.post('/previsualizar-percurso', exigirSessao, async (req, res) => {
    const { partida, destino } = req.body ?? {};

    if (![partida, destino].every(local =>
        typeof local === 'string' &&
        local.trim().length > 0 &&
        local.trim().length <= 80
    )) {
        return res.status(400).json({
            mensagem: 'Preenche a partida e o destino com até 80 carateres cada.',
        });
    }

    try {
        const trajeto = await calcularTrajeto(partida.trim(), destino.trim());
        const [registos] = await db.execute(
            `SELECT pin_id AS id, pin_nome AS nome,
                    pin_latitude AS latitude, pin_longitude AS longitude
             FROM ponto_interesse
             ORDER BY pin_nome, pin_id`,
        );

        const pontosInteresse = registos.map(ponto => ({
            ...ponto,
            latitude: Number(ponto.latitude),
            longitude: Number(ponto.longitude),
        }));

        return res.json({
            coordenadas: trajeto.coordenadas,
            pontosInteresse,
        });
    } catch (erro) {
        console.error('Erro ao pré-visualizar percurso:', erro);
        return res.status(erro.status === 422 ? 422 : 502).json({
            mensagem: erro.status === 422
                ? erro.message
                : 'Não foi possivel carregar o mapa do percurso'
        });
    }
});

router.get('/:id/percurso', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);

    if (!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({ mensagem: 'Edição inválida.' });
    }

    try {
        const [passeios] = await db.execute(
            `SELECT
                p.pas_partida AS partida,
                p.pas_destino AS destino,
                pin.pin_nome AS checkpointNome,
                pin.pin_latitude AS checkpointLatitude,
                pin.pin_longitude AS checkpointLongitude
             FROM edicao e
             JOIN passeio p ON p.pas_id = e.edi_pas_id
             LEFT JOIN passeio_ponto_interesse ppi ON ppi.ppi_id = (
                 SELECT ligacao.ppi_id
                 FROM passeio_ponto_interesse ligacao
                 WHERE ligacao.ppi_pas_id = p.pas_id
                 ORDER BY ligacao.ppi_ordem
                 LIMIT 1
             )
             LEFT JOIN ponto_interesse pin ON pin.pin_id = ppi.ppi_pin_id
             WHERE e.edi_id = ?`,
            [id],
        );

        if (passeios.length === 0) {
            return res.status(404).json({
                mensagem: 'A edição já não existe.',
            });
        }

        const passeio = passeios[0];
        const checkpoint = passeio.checkpointNome == null
            ? null
            : {
                nome: passeio.checkpointNome,
                latitude: Number(passeio.checkpointLatitude),
                longitude: Number(passeio.checkpointLongitude),
            };

        const dados = await calcularTrajeto(passeio.partida, passeio.destino);
        return res.json({ ...dados, checkpoint});
    } catch (erro) {
        console.error('Erro ao calcular percurso:', erro);

        return res.status(erro.status || 502).json({
            mensagem: erro.status === 422
                ? erro.message
                : 'Não foi possível calcular o percurso. Tenta novamente.',
        });
    }
});

router.post('/:id/regresso', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);
    const { origem, destino } = req.body ?? {};

    function coordenadaValida(ponto) {
        return ponto &&
            Number.isFinite(ponto.latitude) &&
            Number.isFinite(ponto.longitude) &&
            Math.abs(ponto.latitude) <= 90 &&
            Math.abs(ponto.longitude) <= 180;
    }

    if (
        !Number.isSafeInteger(id) ||
        id < 1 ||
        !coordenadaValida(origem) ||
        !coordenadaValida(destino)
    ) {
        return res.status(400).json({
            mensagem: 'Não foi possível identificar a localização.',
        });
    }

    try {
        const [edicoes] = await db.execute(
            `SELECT edi_estado AS estado
             FROM edicao
             WHERE edi_id = ?`,
            [id],
        );

        if (edicoes.length === 0) {
            return res.status(404).json({
                mensagem: 'A edição já não existe.',
            });
        }

        if (edicoes[0].estado !== 'emCurso') {
            return res.status(409).json({
                mensagem: 'O passeio já não está em curso.',
            });
        }

        const coordenadas =
            `${origem.longitude},${origem.latitude};` +
            `${destino.longitude},${destino.latitude}`;

        const url = new URL(`/route/v1/driving/${coordenadas}`, routingUrl);
        url.searchParams.set('overview', 'full');
        url.searchParams.set('geometries', 'geojson');
        url.searchParams.set('steps', 'false');
        url.searchParams.set('radiuses', '100;40');

        const resultado = await obterJson(url);
        const rota = resultado.routes?.[0];

        if (
            resultado.code !== 'Ok' ||
            !Array.isArray(rota?.geometry?.coordinates) ||
            rota.geometry.coordinates.length < 2
        ) {
            return res.status(422).json({
                mensagem: 'Não foi possível encontrar um caminho de regresso.',
            });
        }

        return res.json({
            coordenadas: rota.geometry.coordinates,
            distanciaMetros: rota.distance,
            duracaoSegundos: rota.duration,
        });
    } catch (erro) {
        console.error('Erro ao calcular regresso:', erro);

        return res.status(502).json({
            mensagem: 'Não foi possível calcular o regresso. Tenta novamente.',
        });
    }
});

module.exports = router;