// Рисует название игры для заставки в art/splash: node tools/menu_art/make_splash.js (нужен playwright с chromium).
const {chromium} = require('playwright');
const path = require('path');
const OUT = path.resolve(__dirname, '../../art/splash');
(async () => {
	const b = await chromium.launch({args: ['--allow-file-access-from-files']});
	for (const [lang, file] of [['ru', 'neon_title.png'], ['en', 'neon_title_en.png'], ['ru-solid', 'neon_title_b.png'], ['en-solid', 'neon_title_b_en.png']]) {
		const p = await b.newPage({viewport: {width: 700, height: 330}, deviceScaleFactor: 2});
		await p.goto('file://' + path.resolve(__dirname, 'splash_title.html') + '#' + lang);
		await p.waitForTimeout(300);
		await p.locator('.box').screenshot({path: path.join(OUT, file), omitBackground: true});
		await p.close();
		console.log(file);
	}
	await b.close();
})();
