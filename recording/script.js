const {chromium} = require('playwright');

let browser;
let page;
let isShuttingDown = false;

async function startBot() {
  const url = process.env.MEETING_URL;

  browser = await chromium.launch({
    headless: false,
    executablePath: '/usr/bin/google-chrome',
    handleSIGTERM: false,
    handleSIGINT: false,
    handleSIGHUP: false,
    args: [
      '--disable-background-networking',
      '--disable-component-update',
      '--no-default-browser-check',
      '--idle-detection',
      '--disable-renderer-backgrounding',
      '--disable-background-timer-throttling',
      '--disable-backgrounding-occluded-windows',
      '--no-sandbox',
      '--disable-setuid-sandbox',
      '--display=:99',
      '--window-size=1280,720',
      '--use-fake-ui-for-media-stream',
      '--use-fake-device-for-media-stream',
      '--allow-http-screen-capture',
      '--auto-select-desktop-capture-source=Entire screen',
      '--autoplay-policy=no-user-gesture-required',
      '--disable-dev-shm-usage',
      '--disable-gpu',
      '--enable-features=WebRTCPipeWireCapturer',
      '--mute-audio'
    ]
  });

  const context = await browser.newContext({
    viewport: {width: 1280, height: 720},
    permissions: ['microphone', 'camera']
  });

  const origin = new URL(url).origin;

  await context.grantPermissions(['microphone', 'camera'], {origin});

  page = await context.newPage();

  page.on('console', msg => {
    if (msg.text().includes("MRB")) {
      console.log(`[BROWSER LOG]: ${msg.text()}`);
    }
  });

  console.log("Browsing to:", url);

  await page.goto(url, {waitUntil: 'domcontentloaded', timeout: 60000});

  // await page.mouse.click(640, 360);
}

const shutDownWithStopRecording = async (signal) => {
  if (isShuttingDown) {
    return
  }

  isShuttingDown = true;

  console.warn(`--- [${signal}] Signal received. Stopping recording safely... ---`);

  try {
    if (page && !page.isClosed()) {
      await page.evaluate(async () => {
        if (window.socialVideo && window.socialVideo.tabMessageService) {
          window.socialVideo.tabMessageService.sendTabMessage("stop-recording", {});
          console.log("MRB STOP window corriendo...");
          return "Stop recording event sent";
        }
        throw new Error("window.socialVideo is not available");
      }).catch(err => {
        if (!err.message.includes('closed')) {
          throw err
        }
      });

      console.log("Waiting for app to finalize storage...");
      await new Promise(resolve => setTimeout(resolve, 5000));
    }
  } catch (err) {
    console.error("Error during graceful shutdown:", err.message);
  } finally {
    console.log("Closing browser and exiting process.");

    if (browser) {
      await browser.close().catch(() => {
      });
    }

    process.exit(0);
  }
};


const shutDownWithStopRecording = async (signal) => {
  if (isShuttingDown) {
    return;
  }

  isShuttingDown = true;
  console.warn(`--- [${signal}] Signal received. Iniciando cierre elegante... ---`);

  try {
    if (page && !page.isClosed()) {
      console.log("Paso 1: Enviando señal 'stop-recording' al navegador...");

      const evaluation = await Promise.race([
        page.evaluate(() => {
          console.log("MRB: Ejecutando lógica interna de stop...");
          if (window.socialVideo && window.socialVideo.tabMessageService) {
            window.socialVideo.tabMessageService.sendTabMessage("stop-recording", {});
            return "SIGNAL_SENT_SUCCESS";
          }
          return "ERROR_SOCIALVIDEO_NOT_FOUND";
        }),
        new Promise((_, reject) => setTimeout(() => reject(new Error("Timeout en evaluate")), 3000))
      ]);

      console.log(`Paso 2: Resultado del navegador: ${evaluation}`);

      if (evaluation === "SIGNAL_SENT_SUCCESS") {
        console.log("Paso 3: Esperando 10s para finalización de almacenamiento (S3/DB)...");
        for (let i = 10; i > 0; i--) {
          console.log(`Quedan ${i} segundos de gracia...`);
          await new Promise(resolve => setTimeout(resolve, 1000));
        }
      }
    } else {
      console.warn("La página ya estaba cerrada o no existe.");
    }
  } catch (err) {
    console.error("Error durante el cierre (esto es esperado si el browser muere rápido):", err.message);
  } finally {
    console.log("Finalizando: Cerrando navegador y limpiando procesos.");

    try {
      if (browser) {
        // Cerramos con un timeout para no bloquear el cierre del contenedor
        await Promise.race([
          browser.close(),
          new Promise(resolve => setTimeout(resolve, 2000))
        ]);
      }
    } catch (e) {
      console.log("El navegador ya no estaba disponible para cerrar.");
    }

    console.log("=== Proceso terminado exitosamente ===");
    setTimeout(() => process.exit(0), 500);
  }
};


process.on('SIGTERM', () => {
  shutDownWithStopRecording('SIGTERM').catch(err => {
    console.error("Critical error starting bot:", err);
  });
});
process.on('SIGINT', () => shutDownWithStopRecording('SIGINT'));

startBot().catch(err => {
  console.error("Critical error starting bot:", err);
  process.exit(1);
});