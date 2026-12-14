// Картинки главного экрана «Тихая гавань»: node tools/menu_art/make_haven.js
// Рисует tools/menu_art/haven/haven.html и кладёт результат в art/menu/haven. После запуска нужен godot --import.
const {chromium} = require('playwright');
const fs = require('fs');
const path = require('path');
(async () => {
	const out = path.resolve(__dirname, '../../art/menu/haven');
	fs.mkdirSync(out, {recursive: true});
	const b = await chromium.launch({args: ['--allow-file-access-from-files']});
	const p = await b.newPage();
	p.on('pageerror', e => console.log('PAGEERR', e.message));
	await p.goto('file://' + path.resolve(__dirname, 'haven/haven.html'));
	await p.waitForFunction(() => document.title === 'ready');
	const data = await p.evaluate(() => window.OUT);
	for (const k of Object.keys(data)) {
		const ext = data[k].startsWith('data:image/jpeg') ? 'jpg' : 'png';
		fs.writeFileSync(path.join(out, k + '.' + ext), Buffer.from(data[k].split(',')[1], 'base64'));
		console.log(k + '.' + ext);
	}
	await b.close();
})();
