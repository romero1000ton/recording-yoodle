const puppeteer = require('puppeteer');

(async () => {
  const browser = await puppeteer.launch({
    headless: false,
    args: [
      '--no-sandbox',
      '--disable-setuid-sandbox',
      '--autoplay-policy=no-user-gesture-required',
      '--use-fake-ui-for-media-stream',
      '--use-fake-device-for-media-stream',
      '--ignore-gpu-blocklist',
      '--enable-gpu',
      '--use-gl=egl'
    ]
  });

  const page = await browser.newPage();
  const context = browser.defaultBrowserContext();
  await context.overridePermissions(process.env.MEETING_URL, ['microphone', 'camera']);

  await page.goto(process.env.MEETING_URL, {waitUntil: 'networkidle2'});
  console.log("Web page loaded, recording started...");

  async function sendStopCommand() {
    console.log("Ejecutando comando stop en la página...");
    try {
      await page.evaluate(() => {
        window.socialVideo.tabMessageService.sendTabMessage("stop-recording", {});
      });
    } catch (err) {
      console.error("Error ejecutando comando stop:", err);
    }
  }

  page.on('console', async msg => {
    const text = msg.text();

    if (text.includes("STOP_RECORDING_MRB")) {
      //await sendStopCommand();

      const hasButton = await page.evaluate(() => {
        return !!document.querySelector('.sv-stop-button');
      });

      console.log('¿Existe .sv-stop-button en el DOM?', hasButton);
      console.log("Stopping....");
      await page.click('.sv-stop-button');
    }
  });

  const shutdown = async (signal, resolve) => {
    console.log(`Recibida señal ${signal}, enviando stop...`);
    //await sendStopCommand();
    //await browser.close();
    //resolve();
  };

  await new Promise(resolve => {
    process.on('SIGINT', () => shutdown('SIGINT', resolve));
    process.on('SIGTERM', () => shutdown('SIGTERM', resolve));
  });
})();
