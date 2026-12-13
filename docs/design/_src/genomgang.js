// Kelly (moln), Ke111 (D335): skisserna till docs/design/genomgang-1-1.md. Laddas av genomgang.html.
// Exempeltexten är påhittad (biologi åk 9), ingen elevtext.
const I = (id, cls = 'ico', st = '') => `<svg class="${cls}" style="${st}"><use href="#${id}"/></svg>`;
const chev = `<svg class="chev" style="color:var(--ter)"><use href="#chev"/></svg>`;
const status = `<div class="status"><span>9:41</span><span>●●●</span></div>`;
const S = []; const add = (id, tag, cap, f) => S.push({ id, tag, cap, f });

const gear = `<span class="gearb">${I('gear', 'ico', 'width:20px;height:20px')}</span>`;
const tool = (left = '') => `<div class="tool">${left || '<span></span>'}${gear}</div>`;
const caps = (third = 'Skriv åt mig') => `<div class="caps"><span class="cap2">${I('paste')}Klistra in</span><span class="cap2">${I('cam')}Fota</span><span class="cap2">${I('spark')}${third}</span></div>`;
const others = `<div class="sec" style="margin-top:14px">
    <div class="row ic"><span class="sym" style="background:var(--tint);color:var(--ontint)">${I('mic')}</span><div>Spela in<div class="sub">Din egen röst, gratis.</div></div><span class="v">${chev}</span></div>
    <div class="row ic"><span class="sym" style="background:var(--tint);color:var(--ontint)">${I('video')}</span><div>Bifoga en video<div class="sub">Ljudet spelas i dina AirPods.</div></div><span class="v">${chev}</span></div></div>`;
const exam = `<div class="sh">Nästa prov</div><div class="sec"><div class="row"><div>Biologiprovet<div class="sub">5 frågor · cirka 1 min per varv</div></div><span class="v">${I('playc', 'ico', 'width:28px;height:28px;color:var(--tint);stroke:none')}</span></div></div>`;
const bottomBar = `<div class="tb"><span>${I('plus', 'ico', 'width:22px;height:22px;stroke:none')}Nytt prov</span><span style="width:22px"></span></div>`;

const TXT = 'Fotosyntesen. Växter gör socker och syre av koldioxid, vatten och ljus. Det sker i kloroplasterna, där klorofyllet fångar ljuset. Cellandningen. Sockret bryts ner i mitokondrierna och ger energi. Koldioxid och vatten blir kvar.';

add('valkommen', '1. Första starten: en skärm', 'Bara Välkommen, sedan Start. Raderna säger vad man gör med appen, i fetstil utan meningar under. Samtycket för lyssnarlägena kommer först när man startar ett sådant (som A94 sa). Fotnoten är sann för både Spela in och proven.',
  () => `<div class="phone">${status}<div class="content" style="align-items:center">
  <div style="width:92px;height:92px;border-radius:22px;background:linear-gradient(135deg,#ff6a3d,#7a2cff);margin-top:58px"></div>
  <div style="font-size:34px;font-weight:700;text-align:center;line-height:1.12;margin-top:22px">Välkommen<br>till EarMind</div>
  <div style="align-self:stretch;margin-top:24px">
    <div class="welrow">${I('paste')}Klistra in eller fota dina anteckningar</div>
    <div class="welrow">${I('ear')}Lyssna på dem i dina AirPods</div>
    <div class="welrow">${I('quiz')}Gör ett prov av dem och bli förhörd</div></div></div>
  <div style="padding:0 24px 34px;display:flex;flex-direction:column;gap:10px">
    <div class="note" style="color:var(--label);font-size:13px;line-height:1.4">Foton sparas inte. Mikrofonen används bara när du spelar in. <span class="tintc">Läs mer</span></div>
    <div class="btnp">Fortsätt</div></div></div>`);

add('start-tom', '2. Start: anteckningarna direkt', 'Fältet ligger på Start, öppet. Klistra in är systemets PasteButton (ingen fråga om att klistra in), Fota öppnar skannern. Den grå förklaringen är borta. Spela in och Video är vanliga rader. Krediterna syns inte här.',
  () => `<div class="phone g">${status}${tool()}<div class="ttl">Vad vill du höra<br>i örat?</div><div class="content">
  <div class="scard"><div class="field ph">Skriv eller klistra in dina anteckningar</div>${caps()}</div>
  ${others}${exam}</div>${bottomBar}</div>`);

add('start-text', '3. Med text: en knapp', 'Texten i vanlig stil (inte skrivmaskin). Spela i AirPods är den enda fyllda knappen. Raden under säger vad som händer och vad det kostar, och Ändra öppnar resten. Nedre verktygsraden göms medan kortet har text.',
  () => `<div class="phone g">${status}${tool()}<div class="ttl">Vad vill du höra<br>i örat?</div><div class="content">
  <div class="scard"><div class="field"><span class="xclear">✕</span>${TXT.slice(0, 168)}<span class="fade">…</span></div>${caps('Sammanfatta')}</div>
  <div style="padding:16px 16px 0"><div class="btnp" style="height:56px;font-size:19px">${I('play', 'ico', 'width:18px;height:18px;stroke:none')}Spela i AirPods</div>
  <div class="meta">Nu, en gång · 120 krediter · <b>Ändra</b></div>
  <div class="btnt" style="font-size:15px;margin-top:6px">${I('plus', 'ico', 'width:16px;height:16px;stroke:none;vertical-align:-3px')} Lägg till fler</div></div>
  <div class="chips">Senaste <span class="chip">Fotosyntesen</span><span class="chip">Glosor vecka 12</span></div></div></div>`);

add('andra', '4. Ändra: allt annat i ett blad', 'När, hur länge, röst och hastighet. Systemets delar: segment, meny och rader. Ändras något står det i raden på Start ("Om en timme, i en kvart · Gustav").',
  () => `<div class="phone g" style="position:relative">${status}${tool()}<div class="ttl">Vad vill du höra<br>i örat?</div><div class="dim"></div>
  <div class="sheet"><div class="grab"></div><div class="nav" style="height:40px"><span style="width:50px"></span><span class="t">Uppspelning</span><a class="b">Klar</a></div>
  <div class="sh">När?</div><div style="margin:0 16px"><div class="seg"><span class="on">Nu</span><span>Om en timme</span><span>Välj tid…</span></div></div>
  <div class="sec" style="margin-top:18px"><div class="row">Hur länge?<span class="v" style="color:var(--tint)">En gång ${I('down', 'ico', 'width:14px;height:14px')}</span></div>
  <div class="row">Röst<span class="v">Gustav ${chev}</span></div>
  <div class="row">Hastighet<span class="v" style="color:var(--tint)">1,0× ${I('down', 'ico', 'width:14px;height:14px')}</span></div></div>
  <div class="sf">Upprepningar kostar inget. En ny röst blir nytt ljud.</div></div></div>`);

// Spelaren: en för all uppläsning (Säg, Läs upp texten, Fota anteckningar).
const READ = [['h', 'Fotosyntesen'], ['p', ['Växter gör socker och syre av koldioxid, vatten och ljus.', 'Det sker i kloroplasterna, där klorofyllet fångar ljuset.']], ['h', 'Cellandningen'], ['p', ['Sockret bryts ner i mitokondrierna och ger energi.', 'Koldioxid och vatten blir kvar.']]];
const rd = (now, paused = false) => { let k = 0; return `<div class="reader${paused ? ' paused' : ''}" style="padding-top:18px">${READ.map(([t, v]) => t === 'h' ? `<h3>${v}</h3>` : `<p>${v.map(x => { const i = k++; return `<span class="${i === now ? 'now' : i < now ? 'done' : ''}">${x}</span>`; }).join(' ')}</p>`).join('')}</div>`; };
const ptop = `<div class="grab"></div><div class="ptop"><span class="tintc">${I('down', 'ico', 'width:26px;height:26px')}</span><span class="c"><b>Fotosyntesen</b><small>Spelar i AirPods</small></span><span class="tintc" style="text-align:right;font-size:17px">Stoppa</span></div>`;
const transport = (playing = true) => `<div class="transport">${I('prev', 'sm')}${playing ? I('pause', 'big') : I('play', 'big')}${I('next', 'sm')}</div>`;
const legend = first => `<div class="rtaps"><span>● ${first}</span><span>●● Nästa</span><span>●●● Förra</span></div>`;

add('spelare', '5. Spelaren: en för all uppläsning', 'Samma spelare för Säg, Läs upp texten och fotade anteckningar. Vanlig text (SF Pro, title3), meningen som läses halvfet på ljusblått, lästa meningar halvt tonade. Tunn linje i accentfärg, tid kvar till höger. Pilen ned gömmer spelaren och ljudet fortsätter. Stoppa slutar.',
  () => `<div class="phone">${status}${ptop}<div class="pbar2"><i style="width:45%"></i></div><div class="ptime"><span>Mening 3 av 4</span><span>0:21 kvar</span></div>
  ${rd(2)}${transport()}${legend('Paus')}</div>`);

add('spelare-paus', '6. Pausad', 'Markeringen blir grå, ▶ i mitten och en rad om var det fortsätter. Ett tryck på AirPods eller ▶ fortsätter.',
  () => `<div class="phone">${status}${ptop.replace('Spelar i AirPods', 'Pausad')}<div class="pbar2"><i style="width:45%"></i></div><div class="ptime"><span>Mening 3 av 4</span><span>0:21 kvar</span></div>
  ${rd(2, true)}<div class="note" style="padding:6px 0 0;font-size:15px">Fortsätter från början av meningen.</div>${transport(false)}${legend('Fortsätt')}</div>`);

add('spelkort', '7. Spelkortet på Start', 'När spelaren är gömd ligger ett kort överst på Start: titel, var den är och tid kvar, paus och en tunn linje. Ett tryck på kortet öppnar spelaren. Inga ord som "Stycke".',
  () => `<div class="phone g">${status}${tool()}<div class="ttl">Vad vill du höra<br>i örat?</div><div class="content">
  <div class="mini"><span class="pp">${I('pause', 'ico', 'width:20px;height:20px;stroke:none')}</span><div style="flex:1;min-width:0"><div class="t1">Fotosyntesen</div><div class="t2">Spelar i AirPods · 0:21 kvar</div><div class="bar"><i></i></div></div><span class="tintc" style="font-size:15px">Stoppa</span></div>
  <div class="scard" style="margin-top:14px"><div class="field ph" style="min-height:60px">Skriv eller klistra in dina anteckningar</div>${caps()}</div>
  ${exam}</div>${bottomBar}</div>`);

add('slut', '8. Slut på texten', 'Börja om är den fyllda knappen, Klar stänger. Ingenting börjar om av sig självt (utom när man valt i en kvart eller längre).',
  () => `<div class="phone">${status}${ptop.replace('Spelar i AirPods', 'Klart')}<div class="pbar2"><i style="width:100%"></i></div><div class="ptime"><span>Mening 4 av 4</span><span>0:00</span></div>
  <div class="cu"><span style="color:var(--sec)">${I('textdoc', 'ico', 'width:48px;height:48px;stroke-width:1.6')}</span><h2>Slut på texten</h2><p>Du har lyssnat på hela Fotosyntesen.</p></div>
  <div style="padding:0 24px 34px;display:flex;flex-direction:column;gap:8px"><div class="btnp">Börja om</div><div class="btnt">Klar</div></div></div>`);

const root = document.getElementById('screens');
for (const s of S) {
  const side = th => `<div class="side ${th}"><div class="tag">${s.tag}</div>${s.f(th === 'dark')}<div class="cap">${s.cap}</div></div>`;
  root.insertAdjacentHTML('beforeend', `<section class="pair" id="${s.id}">${side('light')}${side('dark')}</section>`);
}
