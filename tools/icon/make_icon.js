// Собирает значок приложения из tools/icon/icon_art.js:
//   node tools/icon/make_icon.js   (нужен playwright с chromium)
// Пишет art/icon/icon_512.png и icon_192.png (скруглённые), icon_fg_432.png (слой адаптивного значка:
// рисунок с запасом по краям, видимая часть — центральные 2/3), icon_bg_432.png (сплошной фон)
// icon_mono_432.png — одноцветный слой для тематических значков Android 13+.
// С переменной STORE_OUT=<файл> дополнительно пишет квадрат 512 без скругления для страницы в Google Play.
const {chromium} = require('playwright');
const fs = require('fs');
const path = require('path');
const OUT = path.resolve(__dirname, '../../art/icon');
const src = fs.readFileSync(path.join(__dirname, 'icon_art.js'), 'utf8');
(async () => {
	const b = await chromium.launch();
	const p = await b.newPage();
	p.on('pageerror', e => console.log('PAGEERR', e.message));
	await p.setContent(`<canvas id="m" width="1536" height="1536"></canvas><script>${src}</script>`);
	const files = await p.evaluate(() => {
		const m = document.getElementById('m'), c = m.getContext('2d');
		c.translate(256, 256);
		ART.A(c, 1024);
		// Уменьшение ступенями вдвое, чтобы линии не рябили.
		const shrink = (srcCanvas, sx, sy, sw, size, round) => {
			let cur = document.createElement('canvas'); cur.width = cur.height = sw;
			cur.getContext('2d').drawImage(srcCanvas, sx, sy, sw, sw, 0, 0, sw, sw);
			while (cur.width / 2 >= size) {
				const n = document.createElement('canvas'); n.width = n.height = cur.width / 2;
				const x = n.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(cur, 0, 0, n.width, n.height); cur = n;
			}
			const o = document.createElement('canvas'); o.width = o.height = size;
			const x = o.getContext('2d'); x.imageSmoothingQuality = 'high';
			if (round) { x.beginPath(); x.roundRect(0, 0, size, size, size * 0.222); x.clip(); }
			x.drawImage(cur, 0, 0, size, size);
			return o.toDataURL('image/png');
		};
		const mono = document.createElement('canvas'); mono.width = mono.height = 1536;
		monoIcon(mono.getContext('2d'), 1536);
		const bg = document.createElement('canvas'); bg.width = bg.height = 432;
		const g = bg.getContext('2d'); g.fillStyle = '#170d54'; g.fillRect(0, 0, 432, 432);
		return {
			'icon_512.png': shrink(m, 256, 256, 1024, 512, true),
			'icon_192.png': shrink(m, 256, 256, 1024, 192, true),
			'store_512.png': shrink(m, 256, 256, 1024, 512, false),
			'icon_fg_432.png': shrink(m, 0, 0, 1536, 432, false),
			'icon_bg_432.png': bg.toDataURL('image/png'),
			'icon_mono_432.png': shrink(mono, 0, 0, 1536, 432, false),
		};
	});
	for (const [name, url] of Object.entries(files)) {
		const file = name === 'store_512.png' ? process.env.STORE_OUT : path.join(OUT, name);
		if (!file) continue;
		fs.writeFileSync(file, Buffer.from(url.split(',')[1], 'base64'));
		console.log(name);
	}
	await b.close();
})();
