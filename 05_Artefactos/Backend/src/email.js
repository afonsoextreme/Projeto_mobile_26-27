const path = require('path');
const nodemailer = require('nodemailer');

require('dotenv').config({
    path: path.join(__dirname, '..', '.env'),
});

let transporte = null;

function smtpConfigurado() {
    return Boolean(process.env.SMTP_HOST);
}

function obterTransporte() {
    if (transporte) return transporte;

    const porta = Number(process.env.SMTP_PORT || 587);

    const seguro = process.env.SMTP_SECURE === 'true' || porta === 465;

    transporte = nodemailer.createTransport({
        host: process.env.SMTP_HOST,
        port: porta,
        secure: seguro,
        requireTLS: !seguro,
        auth: process.env.SMTP_USER
            ? {
                user: process.env.SMTP_USER,
                pass: process.env.SMTP_PASS,
            }
            : undefined,
    });

    return transporte;
}

function escapar(texto) {
    return String(texto)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

async function enviarEmail({ para, assunto, html, texto }) {
    if (!smtpConfigurado()) {
        if (process.env.NODE_ENV === 'production' || process.env.SMTP_DEV_LOG !== 'true') {
            throw new Error('SMTP não configurado no ficheiro .env.');
        }

        // Modo de desenvolvimento: sem SMTP, o email aparece na consola.
        console.log(
            `\n[email:dev] Para: ${para}\n[email:dev] Assunto: ${assunto}\n${texto}\n`,
        );
        return;
    }

    const remetente =
        process.env.MAIL_FROM || `RideSync <${process.env.SMTP_USER}>`;

    await obterTransporte().sendMail({
        from: remetente,
        to: para,
        subject: assunto,
        text: texto,
        html,
    });
}

/* ------------------------------------------------------------------ */
/* Template base: HTML compatível com clientes de email (tabelas e     */
/* estilos inline). As animações CSS aparecem nos clientes que as      */
/* suportam (Apple Mail, iOS Mail, ...) e são ignoradas nos restantes. */
/* ------------------------------------------------------------------ */

const LARANJA = '#FF5A1F';
const LARANJA_ESCURO = '#E5521D';
const ASFALTO = '#111827';
const CINZA = '#64748B';
const LINHA = '#E2E8F0';
const FUNDO = '#F8FAFC';

function moldura({ pre, conteudo }) {
    return `<!DOCTYPE html>
<html lang="pt-PT">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<meta name="supported-color-schemes" content="light">
<title>RideSync</title>
<style>
@keyframes subir {
  from { opacity: 0; transform: translateY(18px); }
  to   { opacity: 1; transform: translateY(0); }
}
@keyframes aparecer {
  0%   { opacity: 0; transform: scale(0.6); }
  70%  { opacity: 1; transform: scale(1.08); }
  100% { opacity: 1; transform: scale(1); }
}
@keyframes brilho {
  0%, 100% { box-shadow: 0 0 0 0 rgba(255, 90, 31, 0.0); }
  50%      { box-shadow: 0 0 0 8px rgba(255, 90, 31, 0.14); }
}
@keyframes estrada {
  from { background-position: 0 0; }
  to   { background-position: 48px 0; }
}
.cartao { animation: subir 0.7s ease-out both; }
.digito { animation: aparecer 0.55s ease-out both, brilho 2.8s ease-in-out 1.2s infinite; }
.d1 { animation-delay: 0.20s, 1.2s; }
.d2 { animation-delay: 0.28s, 1.3s; }
.d3 { animation-delay: 0.36s, 1.4s; }
.d4 { animation-delay: 0.44s, 1.5s; }
.d5 { animation-delay: 0.52s, 1.6s; }
.d6 { animation-delay: 0.60s, 1.7s; }
.faixa { animation: estrada 2.4s linear infinite; }
@media only screen and (max-width: 520px) {
  .conteudo { padding: 24px 18px !important; }
  .digito { width: 40px !important; height: 52px !important; font-size: 26px !important; line-height: 52px !important; }
}
@media (prefers-reduced-motion: reduce) {
  .cartao, .digito, .faixa { animation: none !important; }
}
</style>
</head>
<body style="margin:0;padding:0;background-color:${FUNDO};">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;color:${FUNDO};">${escapar(pre)}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color:${FUNDO};">
  <tr>
    <td align="center" style="padding:32px 12px;">
      <table role="presentation" class="cartao" width="560" cellpadding="0" cellspacing="0" border="0" style="width:100%;max-width:560px;background-color:#FFFFFF;border:1px solid ${LINHA};border-radius:20px;overflow:hidden;">
        <tr>
          <td align="center" style="background-color:${LARANJA};background-image:linear-gradient(135deg,${LARANJA} 0%,${LARANJA_ESCURO} 100%);padding:36px 24px 28px 24px;">
            <table role="presentation" cellpadding="0" cellspacing="0" border="0">
              <tr>
                <td align="center" style="width:64px;height:64px;background-color:#FFFFFF;border-radius:32px;font-size:32px;line-height:64px;">&#128274;</td>
              </tr>
            </table>
            <div style="font-family:'Poppins','Segoe UI',Helvetica,Arial,sans-serif;font-size:28px;font-weight:700;color:#FFFFFF;margin-top:14px;letter-spacing:0.5px;">RideSync</div>
            <div style="font-family:'Poppins','Segoe UI',Helvetica,Arial,sans-serif;font-size:13px;color:#FFE4D6;margin-top:4px;">Organiza. Conduz. Partilha.</div>
          </td>
        </tr>
        <tr>
          <td class="faixa" style="height:6px;line-height:6px;font-size:0;background-color:${ASFALTO};background-image:repeating-linear-gradient(90deg,${ASFALTO} 0,${ASFALTO} 24px,#FFFFFF 24px,#FFFFFF 36px,${ASFALTO} 36px,${ASFALTO} 48px);background-size:48px 6px;">&nbsp;</td>
        </tr>
        <tr>
          <td class="conteudo" style="padding:36px 36px 28px 36px;font-family:'Poppins','Segoe UI',Helvetica,Arial,sans-serif;color:${ASFALTO};">
            ${conteudo}
          </td>
        </tr>
        <tr>
          <td style="padding:0 36px 32px 36px;font-family:'Poppins','Segoe UI',Helvetica,Arial,sans-serif;">
            <div style="border-top:1px solid ${LINHA};padding-top:20px;font-size:12px;line-height:18px;color:${CINZA};text-align:center;">
              Recebeste este email porque foi feito um pedido na tua conta RideSync.<br>
              Este é um email automático, por favor não respondas.
            </div>
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>
</body>
</html>`;
}

function emailCodigoRecuperacao({ nome, codigo, validadeMinutos }) {
    const primeiroNome = escapar(String(nome).trim().split(/\s+/)[0] || '');

    const digitos = String(codigo)
        .split('')
        .map(
            (d, i) =>
                `<td style="padding:0 4px;"><div class="digito d${i + 1}" style="width:46px;height:60px;line-height:60px;text-align:center;font-family:'Poppins','Segoe UI',Helvetica,Arial,sans-serif;font-size:30px;font-weight:700;color:${ASFALTO};background-color:${FUNDO};border:2px solid ${LARANJA};border-radius:12px;">${escapar(d)}</div></td>`,
        )
        .join('');

    const conteudo = `
            <h1 style="margin:0 0 12px 0;font-size:24px;line-height:32px;font-weight:700;color:${ASFALTO};">Olá${primeiroNome ? `, ${primeiroNome}` : ''}! &#128075;</h1>
            <p style="margin:0 0 24px 0;font-size:15px;line-height:24px;color:${CINZA};">
              Recebemos um pedido para redefinir a palavra-passe da tua conta.
              Introduz o código abaixo na aplicação para continuares:
            </p>
            <table role="presentation" align="center" cellpadding="0" cellspacing="0" border="0" style="margin:0 auto 24px auto;">
              <tr>${digitos}</tr>
            </table>
            <table role="presentation" align="center" cellpadding="0" cellspacing="0" border="0" style="margin:0 auto 24px auto;">
              <tr>
                <td style="background-color:#FFF4EE;border-radius:999px;padding:8px 16px;font-size:13px;color:${LARANJA_ESCURO};font-weight:600;">
                  &#9201; O código é válido durante ${validadeMinutos} minutos
                </td>
              </tr>
            </table>
            <p style="margin:0;font-size:14px;line-height:22px;color:${CINZA};">
              <strong style="color:${ASFALTO};">Não foste tu?</strong>
              Ignora este email. A tua palavra-passe continua igual e ninguém
              consegue alterá-la sem este código. Nunca partilhes o código com ninguém.
            </p>`;

    const texto = [
        `Olá${primeiroNome ? `, ${String(nome).trim().split(/\s+/)[0]}` : ''}!`,
        '',
        'Recebemos um pedido para redefinir a palavra-passe da tua conta RideSync.',
        `O teu código é: ${codigo}`,
        `O código é válido durante ${validadeMinutos} minutos.`,
        '',
        'Se não foste tu, ignora este email. Nunca partilhes o código com ninguém.',
    ].join('\n');

    return {
        assunto: 'Recuperação da palavra-passe RideSync',
        html: moldura({
            pre: 'Usa o código deste email para recuperar a tua conta RideSync.',
            conteudo,
        }),
        texto,
    };
}

function emailPasswordAlterada({ nome }) {
    const primeiroNome = escapar(String(nome).trim().split(/\s+/)[0] || '');

    const conteudo = `
            <table role="presentation" align="center" cellpadding="0" cellspacing="0" border="0" style="margin:0 auto 20px auto;">
              <tr>
                <td class="digito d1" align="center" style="width:64px;height:64px;background-color:#DCFCE7;border-radius:32px;font-size:32px;line-height:64px;">&#9989;</td>
              </tr>
            </table>
            <h1 style="margin:0 0 12px 0;font-size:24px;line-height:32px;font-weight:700;color:${ASFALTO};text-align:center;">Palavra-passe alterada</h1>
            <p style="margin:0 0 24px 0;font-size:15px;line-height:24px;color:${CINZA};text-align:center;">
              Olá${primeiroNome ? `, ${primeiroNome}` : ''}! A palavra-passe da tua conta foi
              alterada com sucesso. Já podes iniciar sessão com a nova palavra-passe.
            </p>
            <p style="margin:0;font-size:14px;line-height:22px;color:${CINZA};">
              <strong style="color:${ASFALTO};">Não foste tu?</strong>
              Pede imediatamente uma nova recuperação de palavra-passe na aplicação
              para voltares a ter o controlo da tua conta.
            </p>`;

    const texto = [
        `Olá${primeiroNome ? `, ${String(nome).trim().split(/\s+/)[0]}` : ''}!`,
        '',
        'A palavra-passe da tua conta RideSync foi alterada com sucesso.',
        '',
        'Se não foste tu, pede imediatamente uma nova recuperação de palavra-passe na aplicação.',
    ].join('\n');

    return {
        assunto: 'A tua palavra-passe RideSync foi alterada',
        html: moldura({
            pre: 'A palavra-passe da tua conta foi alterada com sucesso.',
            conteudo,
        }),
        texto,
    };
}

module.exports = {
    enviarEmail,
    emailCodigoRecuperacao,
    emailPasswordAlterada,
};