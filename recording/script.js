const { chromium } = require('playwright');

(async () => {
  // MEETING_URL desde variable de entorno o fallback
  const url = process.env.MEETING_URL;

  const browser = await chromium.launch({
    headless: false, // DEBE ser false para usar el DISPLAY :99
    args: [
      '--no-sandbox',
      '--disable-setuid-sandbox',
      '--display=:99',
      '--window-size=1280,720',
      '--start-maximized',
      '--use-fake-ui-for-media-stream', // Auto-permite Mic y Cam
      '--auto-select-tab-capture-source-by-title=Yoodle', // Selecciona el tab por título
      '--enable-features=WebRTCPipeWireCapturer',
      '--disable-features=UserNativeGpuMemoryBuffer',
      '--disable-dev-shm-usage',
      '--disable-gpu',
      '--disable-software-rasterizer'
    ]
  });

  const context = await browser.newContext({
    viewport: { width: 1280, height: 720 },
    permissions: ['microphone', 'camera']
  });

  // Forzar permisos para el origen específico
  const origin = new URL(url).origin;
  await context.grantPermissions(['microphone', 'camera'], { origin });

  const page = await context.newPage();

  // Log de consola de la web para ver los mensajes "MRB"
  page.on('console', msg => {
    if (msg.text().includes("MRB")) {
      console.log(`[BROWSER LOG]: ${msg.text()}`);
    }
  });

  console.log("Navegando a:", url);
  await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 60000 });

  // Esperar a que la app Angular cargue completamente
  await page.waitForTimeout(60000);

  // Gesto de usuario: Click en el centro para desbloquear AudioContext
  await page.mouse.click(640, 360);
  console.log("Gesto de usuario simulado.");

  // Aquí tu aplicación Angular ejecutará (navigator.mediaDevices.getDisplayMedia)
  // El flag --auto-select-tab-capture-source-by-title se encargará del resto.

  // Mantener el proceso vivo
  process.on('SIGTERM', async () => {
    console.log("Cerrando grabador...");
    await browser.close();
    process.exit();
  });
})();