// Kelly (moln), Ke110 (D334): skisserna till docs/design/vandkort-ipad.md. Laddas av vandkort.html.
// Exempelprovet är påhittat (biologi åk 9), ingen elevtext.
const I = (id, cls = 'ico', st = '') => `<svg class="${cls}" style="${st}"><use href="#${id}"/></svg>`;
const chev = `<svg class="chev" style="color:var(--ter)"><use href="#chev"/></svg>`;
const status = `<div class="status"><span>9:41</span><span>●●●</span></div>`;
const back = t => `<a>${I('back', 'ico', 'width:12px;height:20px;stroke:none')}${t}</a>`;
const S = []; const add = (id, tag, cap, f, kind = 'pair') => S.push({ id, tag, cap, f, kind });

const Q = [
  ['Varför behövs klorofyll?', 'Klorofyll fångar energin i solljuset.', 'Med den energin gör växten socker av koldioxid och vatten. Utan klorofyll får växten ingen näring, och därför är bladen gröna där fotosyntesen sker.'],
  ['Vad blir det av sockret?', 'Sockret är växtens mat och byggmaterial.', 'Det bryts ner i cellandningen och ger energi, eller blir stärkelse och cellulosa.'],
  ['Var sker cellandningen?', 'I mitokondrierna, i alla levande celler.', ''],
  ['Hur kommer koldioxiden in?', 'Genom klyvöppningarna på bladens undersida.', ''],
  ['Vad är en producent?', 'En organism som gör sin egen näring, som växter.', ''],
];

// Provets skärm i dag (A87) med den nya raden Vändkort överst. sub = raden under Vändkort.
const drill = (sub = 'Öva utan ljud, ett kort i taget.', narrow = true) => `
  <div class="nav">${back('Prov')}<span class="tbicons">${I('share')}${I('more')}</span></div>
  <div class="lt">Biologiprovet</div>
  <div class="content">
  <div class="sf" style="padding:0 16px 10px;font-size:15px">20 frågor · åk 9</div>
  <div class="sec"><div class="row ic"><span class="sym" style="background:var(--tint);color:var(--ontint)">${I('cards')}</span><div>Vändkort<div class="sub">${sub}</div></div><span class="v">${chev}</span></div></div>
  <div class="sh">Frågor</div>
  <div class="sec">${Q.map(([q, s], i) => `<div class="row q"><span class="num">${i + 1}</span><div style="min-width:0"><div class="t">${q}</div><div class="sub" style="${narrow ? '' : 'max-width:none'}">${s}</div></div></div>`).join('')}</div>
  </div><div class="bottom"><div class="btnp">${I('play', 'ico', 'width:16px;height:16px;stroke:none')}Starta prov</div></div>`;

const topBar = (pos, frac) => `<div class="nav"><span class="tintc" style="width:72px">${I('xmark', 'ico', 'width:20px;height:20px')}</span><span class="t navsub">Vändkort<small>Biologiprovet</small></span><span style="width:72px;white-space:nowrap;text-align:right;color:var(--sec);font-weight:600;font-variant-numeric:tabular-nums">${pos}</span></div>
  <div class="prog"><i style="width:${frac}%"></i></div>`;

const front = (q) => `<div class="card"><div class="lab">Fråga</div><div class="fq">${q}</div><div class="hint">Tryck på kortet för att vända det</div></div>`;
const backside = ([q, s, l], big = false) => `<div class="card"${big ? ' style="min-height:0"' : ''}><div class="lab">Svar</div><div class="qsmall">${q}</div>
  <div class="fa"${big ? ' style="font-size:28px"' : ''}>${l || s ? `<b>${s}</b>${l ? ' ' + l : ''}` : ''}</div>${big ? '' : '<div class="hint">Tryck på kortet för att se frågan</div>'}</div>`;

add('ingang', 'Vägen in: provets skärm', 'En ny rad överst i listan, ovanför Frågor. Starta prov är fortfarande den enda blå knappen. Raden finns bara när provet har minst en fråga.',
  () => `<div class="phone g">${status}${drill()}</div>`);

add('ingang-kvar', '… när några inte satt förra gången', 'Raden säger hur många kort som är kvar att kunna. De kommer först nästa gång. Sparas bara på telefonen.',
  () => `<div class="phone g">${status}${drill('6 kort att öva mer på')}</div>`);

add('framsida', 'Framsidan: frågan', 'Ett kort utan skugga, i listans kortfärg. Frågan stort. Hela kortet är en knapp, och under det finns en blå knapp som gör samma sak. Krysset stänger direkt, utan fråga, och platsen sparas.',
  () => `<div class="phone g">${status}${topBar('7 av 20', 30)}<div class="content">${front(Q[0][0])}</div>
  <div class="bottom" style="border:0;background:var(--gbg)"><div class="btnp">Visa svar</div></div></div>`);

add('baksida', 'Baksidan: svaret', 'Frågan står kvar litet överst. Den första meningen (det korta svaret) är halvfet, som i spelaren. Två knappar: Inte än och Kan. Ett tryck på kortet vänder tillbaka.',
  () => `<div class="phone g">${status}${topBar('7 av 20', 30)}<div class="content">${backside(Q[0])}</div>
  <div class="bottom" style="border:0;background:var(--gbg)"><div class="two"><div class="btns">Inte än</div><div class="btnp">Kan</div></div></div></div>`);

add('klart', 'Slut på korten', 'Hur många du kan, och alla som inte satt (listan rullar om de är många). Huvudknappen övar bara på dem. Klar stänger. Inget mer sparas än vilka kort som inte satt.',
  () => `<div class="phone g">${status}<div class="nav"><span style="width:60px"></span><span class="t">Vändkort</span><span style="width:60px"></span></div>
  <div class="content"><div class="big2">Du kan 14 av 20.</div><div class="lead">De 6 du inte kan än kommer först nästa gång.</div>
  <div class="sh">Inte än</div><div class="sec">${Q.slice(1, 5).map(([q]) => `<div class="row">${q}</div>`).join('')}<div class="row">Vad är en konsument?</div><div class="row">Vad behöver fotosyntesen?</div></div></div>
  <div class="bottom" style="border:0;background:var(--gbg)"><div class="btnp">Öva på de 6 igen</div><div class="btnt">Klar</div></div></div>`);

add('klart-alla', 'Alla satt', 'Ingen lista och bara en knapp. Nästa gång börjar korten från fråga 1 igen.',
  () => `<div class="phone g">${status}<div class="nav"><span style="width:60px"></span><span class="t">Vändkort</span><span style="width:60px"></span></div>
  <div class="content"><div class="big2">Du kan alla 20.</div><div class="lead">Nästa gång börjar korten från fråga 1.</div></div>
  <div class="bottom" style="border:0;background:var(--gbg)"><div class="btnp">Klar</div></div></div>`);

add('tomt', 'Tomt läge', 'Systemets tomma läge, om provet inte har några frågor när korten öppnas (till exempel om alla togs bort). En kort med fråga men utan svar visar "Inget svar än" på baksidan.',
  () => `<div class="phone g">${status}<div class="nav"><span class="tintc" style="width:72px">${I('xmark', 'ico', 'width:20px;height:20px')}</span><span class="t navsub">Vändkort<small>Biologiprovet</small></span><span style="width:60px"></span></div>
  <div class="cu"><span style="color:var(--sec)">${I('cards', 'ico', 'width:56px;height:56px;stroke-width:1.4')}</span><h2>Inga frågor än</h2><p>Lägg till frågor i provet, så blir de vändkort.</p></div>
  <div class="bottom" style="border:0;background:var(--gbg)"><div class="btnp">Stäng</div></div></div>`);

add('storsta', 'Största text (AX5)', 'Kortet växer och rullar inuti. Knapparna staplas: Kan överst, Inte än under. Inga ord kapas.',
  () => `<div class="phone g">${status}<div class="nav"><span class="tintc" style="width:40px">${I('xmark', 'ico', 'width:24px;height:24px')}</span><span class="t" style="font-size:22px">7 av 20</span><span style="width:40px"></span></div>
  <div class="content">${backside(Q[0], true)}</div>
  <div class="bottom" style="border:0;background:var(--gbg)"><div class="btnp" style="height:64px;font-size:26px">Kan</div><div class="btns" style="height:64px;font-size:26px">Inte än</div></div></div>`);

// iPad: samma vyer i en spalt på högst 672 punkter (systemets läsbara bredd vid standardtext). Streckade linjer = spaltens kanter.
const ipad = (w, h, inner, guides = true) => `<div class="ipad" style="width:${w}px;height:${h}px">${status}${guides ? `<span class="guide" style="left:${(w - 672) / 2}px"></span><span class="guide" style="left:${(w + 672) / 2}px"></span>` : ''}<div class="col">${inner}</div></div>`;
const ipadFront = `${topBar('7 av 20', 30)}<div class="content" style="justify-content:center"><div style="max-width:560px;width:100%;margin:0 auto">${front(Q[0][0])}</div></div>
  <div class="bottom" style="border:0;background:var(--gbg);align-items:center"><div class="btnp" style="width:100%;max-width:440px">Visa svar</div></div>`;
add('ipad-prov', 'iPad: provets skärm, stående och liggande', 'Listan, rubriken och knappen ligger i en spalt på högst 672 punkter i mitten. Bakgrunden går ut till kanterna. Huvudknappen är högst 440 punkter bred. Smalare fönster (delad skärm) ser ut som på iPhone.',
  () => `<div class="ipadwrap"><div class="tag">Stående 820 × 1180</div><div style="zoom:.55">${ipad(820, 1180, drill(undefined, false).replace('<div class="btnp">', '<div class="btnp" style="width:100%;max-width:440px;align-self:center">'))}</div></div>
         <div class="ipadwrap"><div class="tag">Liggande 1180 × 820</div><div style="zoom:.55">${ipad(1180, 820, drill(undefined, false).replace('<div class="btnp">', '<div class="btnp" style="width:100%;max-width:440px;align-self:center">'))}</div></div>`, 'ipad');
add('ipad-vandkort', 'iPad: vändkort, stående och liggande', 'Kortet är högst 560 punkter brett och står mitt på skärmen. Knapparna är högst 440 punkter breda. Liggande rullar kortet om svaret är långt.',
  () => `<div class="ipadwrap"><div class="tag">Stående</div><div style="zoom:.55">${ipad(820, 1180, ipadFront)}</div></div>
         <div class="ipadwrap"><div class="tag">Liggande</div><div style="zoom:.55">${ipad(1180, 820, ipadFront)}</div></div>`, 'ipad');

const root = document.getElementById('screens');
for (const s of S) {
  if (s.kind === 'ipad') {
    for (const th of ['light', 'dark'])
      root.insertAdjacentHTML('beforeend', `<section class="ipadstage ${th}" id="${s.id}-${th === 'light' ? 'ljust' : 'morkt'}"><div style="display:flex;flex-direction:column;gap:12px;align-items:center"><div class="tag">${s.tag}</div><div style="display:flex;gap:28px;align-items:flex-start">${s.f()}</div><div class="cap" style="max-width:900px">${s.cap}</div></div></section>`);
    continue;
  }
  const side = th => `<div class="side ${th}"><div class="tag">${s.tag}</div>${s.f(th === 'dark')}<div class="cap">${s.cap}</div></div>`;
  root.insertAdjacentHTML('beforeend', `<section class="pair" id="${s.id}">${side('light')}${side('dark')}</section>`);
}
