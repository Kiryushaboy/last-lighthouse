// Рисует картинки главного экрана «Бездна под маяком» в art/menu/abyss:
// node tools/menu_art/make_abyss.js [часть имени файла] (нужен playwright с chromium).
const {chromium} = require('playwright');
const path = require('path');
const OUT = path.resolve(__dirname, '../../art/menu/abyss');
const page_url = 'file://' + path.resolve(__dirname, 'abyss.html');
const ONLY = process.argv[2];
const CREATURES = ['crab', 'jellyfish', 'squid', 'puffer', 'shell', 'eel', 'narwhal', 'angler', 'seahorse', 'ghost', 'ember', 'weed', 'wisp', 'bat', 'leech'];
(async () => {
	const b = await chromium.launch({args: ['--allow-file-access-from-files']});
	const shot = async (what, file, scale, opts = {}) => {
		if (ONLY && !file.includes(ONLY)) return;
		const p = await b.newPage({viewport: {width: 420, height: 1040}, deviceScaleFactor: scale});
		p.on('pageerror', e => console.log('PAGEERR', what, e.message));
		await p.goto(page_url + '#' + what);
		await p.waitForTimeout(200);
		await p.locator('.box').first().screenshot({path: path.join(OUT, file), omitBackground: true, ...opts});
		await p.close();
		console.log(file);
	};
	for (let k = 0; k < 10; k++) {
		await shot('bg' + k, `bg_ch${k}.jpg`, 2, {type: 'jpeg', quality: 86});
		await shot('bgc' + k, `sea_ch${k}.jpg`, 2, {type: 'jpeg', quality: 86});
		await shot('lh' + k, `lighthouse_ch${k}.png`, 3);
		await shot('boss' + k, `boss_ch${k}.png`, 2);
	}
	await shot('buoy0', 'buoy.png', 3);
	await shot('buoy1', 'buoy_gold.png', 3);
	for (const n of CREATURES) {
		await shot('cr_' + n, `${n}.png`, 2);
		await shot('crd_' + n, `${n}_dark.png`, 2);
	}
	await b.close();
})();
