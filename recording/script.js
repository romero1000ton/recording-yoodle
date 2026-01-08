const { chromium } = require('playwright');

(async () => {
  const url = process.env.MEETING_URL;

  const browser = await chromium.launch({
    headless: false,
    executablePath: '/usr/bin/google-chrome',
    args: [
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
    viewport: { width: 1280, height: 720 },
    permissions: ['microphone', 'camera']
  });

  const origin = new URL(url).origin;
  await context.grantPermissions(['microphone', 'camera'], { origin });

  const page = await context.newPage();

  page.on('console', msg => {
    if (msg.text().includes("MRB")) {
      console.log(`[BROWSER LOG]: ${msg.text()}`);
    }
  });

  console.log("Navegando a:", url);
  await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 60000 });

  await page.waitForTimeout(60000);

  await page.mouse.click(640, 360);
  console.log("Gesto de usuario simulado.");

  process.on('SIGTERM', async () => {
    console.log("Cerrando grabador...");
    await browser.close();
    process.exit();
  });
})();