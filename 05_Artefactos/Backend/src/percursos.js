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
    const resposta = await fetch(url,{
        headers: {
            'User-Agent':
                'RideSync-Prototype/1.0 (https://github.com/afonsoextreme/Projeto_mobile_26-27)',
            'Accept': 'application/json',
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

        const espera = Math.max(
            0,
            1100 - (Date.now() - ultimoPedido),
        );

        if (espera > 0) {
            await new Promise(resolve => setTimeout(resolve, espera));
        }

        const url = new URL(geocodingUrl);
        url.searchParams.set('q',texto);
        url.searchParams.set('format','jsonv2');
        url.searchParams.set('limit','1');
        url.searchParams.set('countrycodes','pt');

        ultimoPedido = Date.now();
        
        const resultados = await obterJson(url);

        if (!Array.isArray(resultados) || resultados.length === 0) {
            const erro = new Error(
                `Não foi possivel encontrar "${texto}". Usa um local mais especifico.`,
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

router.get('/:id/percurso', exigirSessao, async (req, res) => {
    const id = Number(req.params.id);

    if (!Number.isSafeInteger(id) || id < 1) {
        return res.status(400).json({
            mensagem: 'Passeio inválido.',
        });
    }

    try {
        const [passeios] = await db.execute(
            `SELECT
                pas_partida AS partida,
                pas_destino AS destino
             FROM passeio
             WHERE pas_id = ?`,
             [id],
        );

        if (passeios.length === 0) {
            return res.status(404).json({
                mensagem: 'O passeio já não existe.',
            });
        }

        const passeio = passeios[0];
        const chave = JSON.stringify([
            passeio.partida,
            passeio.destino,
        ]);

        const existente = percursosCache.get(chave);

        if (existente && existente.expira > Date.now()) {
            return res.json(existente.dados);
        }

        const partida = await localizarLocal(passeio.partida);
        const destino = await localizarLocal(passeio.destino);

        const coordenadas = 
            `${partida.longitude},${partida.latitude};` +
            `${destino.longitude},${destino.latitude}`;

        const url = new URL(
            `/route/v1/driving/${coordenadas}`,
            routingUrl,
        );

        url.searchParams.set('overview','full');
        url.searchParams.set('geometries','geojson');
        url.searchParams.set('steps','false');

        const resultado = await obterJson(url);
        const rota = resultado.routes?.[0];

        if (
            resultado.code !== 'Ok' ||
            !rota ||
            !Array.isArray(rota.geometry?.coordinates) ||
            rota.geometry.coordinates.length < 2
        ) {
            return res.status(422).json ({
                mensagem:
                    'Não foi possivel encontrar um percurso de carro entre esses locais.',
            });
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

        return res.json(dados);
    } catch (erro) {
        console.error('Erro ao calcular percurso:', erro);

        return res.status(erro.status || 502).json({
            mensagem: erro.status === 422
                ? erro.message
                : 'Não foi possivel calcular o percurso. Tenta novamente.',
        });
    }
});

router.post('/:id/regresso',exigirSessao, async (req, res) => {
    const id = Number(req.params.id);
    const { origem, destino } = req.body ?? {};

    function coordenadaValida(ponto) {
        return ponto &&
            typeof ponto.latitude === 'number' &&
            typeof ponto.longitude === 'number' &&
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
            mensagem: 'Não foi possivel identificar a localização.',
        });
    }

    try {
        const[passeios] = await db.execute(
            `SELECT pas_estado AS estado
            FROM passeio
            WHERE pas_id = ?`,
            [id],
        );

        if (passeios.length === 0) {
            return res.status(404).json({
                mensagem: 'O passeio já não existe.',
            });
        }
        
        if (passeios[0].estado !== 'emCurso') {
            return res.status(409).json({
                mensagem: 'O passeio já não está em curso.',
            });
        }

        const coordenadas =
            `${origem.longitude},${origem.latitude};`+
            `${destino.longitude},${destino.latitude}`;
            
        const url = new URL(
            `/route/v1/driving/${coordenadas}`,
            routingUrl,
        );

        url.searchParams.set('overview','full');
        url.searchParams.set('geometries','geojson');
        url.searchParams.set('steps','false');
        
        url.searchParams.set('radiuses','100;40');

        const resultado = await obterJson(url);
        const rota = resultado.routes?.[0];

        if (
            resultado.code !== 'Ok' ||
            !Array.isArray(rota?.geometry?.coordinates) ||
            rota.geometry.coordinates.length < 2
        ) {
            return res.status(422).json({
                mensagem: 'Não foi possivel encontrar um caminho de regresso.',
            });
        }

        return res.json({
            coordenadas: rota.geometry.coordinates,
            distanciaMetros: rota.distance,
            duracaoSegundos: rota.duration,
        });
    } catch (erro) {
        console.error('Erro ao caluclar regresso:', erro.message);

        return res.status(502).json ({
            mensagem: 'Não foi possivel calcular o regresso. Vamos tentar novamente.',
        });
    }
});

module.exports = router;