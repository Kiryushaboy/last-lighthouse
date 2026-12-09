// Рисует картинки главного меню в art/menu: node tools/menu_art/make.js (нужен playwright с chromium).
const {chromium} = require('playwright');
const path = require('path');
const OUT = path.resolve(__dirname, '../../art/menu');
const page_url = 'file://' + path.resolve(__dirname, 'gen.html');
const ONLY = process.argv[2];  // необязательно: рисовать только значки, имя которых содержит эту строку
(async () => {
	const b = await chromium.launch({args: ['--allow-file-access-from-files']});
	const shot = async (what, file, scale, opts = {}) => {
		if (ONLY && !file.includes(ONLY)) return;
		const p = await b.newPage({viewport: {width: 420, height: 960}, deviceScaleFactor: scale});
		await p.goto(page_url + '#' + what);
		await p.waitForTimeout(150);
		await p.locator('.box').screenshot({path: path.join(OUT, file), omitBackground: true, ...opts});
		await p.close();
		console.log(file);
	};
	for (let k = 0; k < 10; k++) await shot('bg' + k, `bg_ch${k}.jpg`, 1080 / 390, {type: 'jpeg', quality: 88});
	await shot('lighthouse', 'lighthouse.png', 3);
	await shot('beam', 'beam.png', 2);
	await shot('islands', 'islands.png', 1080 / 390);
	await shot('cta', 'play.png', 3);
	await shot('cta_off', 'play_off.png', 3);
	for (const n of ['flame', 'star_on', 'star_off', 'gear', 'eye', 'shell', 'lighthouse', 'chest_gold', 'chest_violet',
			'bonus', 'hero', 'check', 'play', 'sound', 'music', 'vibro'])
		await shot('icon_' + n, `icon_${n}.png`, 4);
	await b.close();
})();
