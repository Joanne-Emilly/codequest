import {getClient,getUser,isTeacher} from './cloud.js';
const $=s=>document.querySelector(s);
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const msg=s=>$('#status').textContent=s;
const rows=[
 ['Biblioteca','2026-11-02','confirmada'],['Laboratório','2026-11-03','confirmada'],
 ['Laboratório','2026-11-04','confirmada'],['Biblioteca','2026-11-05','cancelada'],
 ['Biblioteca','2026-11-06','cancelada'],['Biblioteca','2026-10-30','confirmada']
];
const demo=new URLSearchParams(location.search).has('demo');
let student,teacher,client,draftKey,lastSQL='',output='',token,roster=[],history=[],reviews=[],classList=[];
const read=(k,d)=>JSON.parse(localStorage.getItem(k)||JSON.stringify(d));
const demoKey='cq-bncc-revisao-v1';
function state(e){
 if(!e)return 'Ainda sem evidência';
 const f=reviews.find(r=>r.evidence_id===e.id);
 if(!f)return 'Aguardando avaliação';
 return f.construction==='Autonomia'&&f.interpretation==='Autonomia'?'Demonstrou com autonomia':'Precisa de apoio';
}
function historyHTML(entries){
 return entries.map((e,i)=>{
 const f=reviews.find(r=>r.evidence_id===e.id);
 return '<details><summary>Tentativa '+(entries.length-i)+' · '+state(e)+'</summary><pre>'+esc(e.query_text)+'\n\n'+esc(e.result_text)+'</pre><p>'+esc(e.explanation)+'</p>'+(f?'<p>Consulta: '+esc(f.construction)+' · Interpretação: '+esc(f.interpretation)+'</p><p>Devolutiva: '+esc(f.note)+'</p><p>Retomada: '+esc(f.retry)+'</p>':'')+'</details>';
 }).join('');
}
async function data(q){const r=await q;if(r.error)throw Error(r.error.message);return r.data}
async function load(){
 if(demo){
 const db=read(demoKey,{history:[],reviews:[]});
 history=db.history.filter(e=>teacher||e.student_id===student);reviews=db.reviews.filter(f=>history.some(e=>e.id===f.evidence_id));
 classList=[{id:1,name:'Turma de revisão'}];roster=['Lia','Rui'].map(n=>({student_id:n,display_name:n,class_id:1}));
 }else{
 [history,reviews]=await Promise.all([data(client.from('cq_evidence').select('*').eq('alignment','reservas').order('created_at',{ascending:false})),data(client.from('cq_feedback').select('*'))]);
 if(teacher)[classList,roster]=await Promise.all([data(client.from('cq_classes').select('id,name')),data(client.from('cq_enrollments').select('*'))]);
 }
 if(teacher)panel();else lesson();
}
async function persist(kind,row){
 if(demo){
 const db=read(demoKey,{history:[],reviews:[]});const list=db[kind];const key=kind==='history'?'id':'evidence_id';
 if(!list.some(x=>x[key]===row[key]))list.unshift({...row,student_id:student,created_at:new Date().toISOString()});
 localStorage.setItem(demoKey,JSON.stringify(db));return;
 }
 const table=kind==='history'?'cq_evidence':'cq_feedback',key=kind==='history'?'id':'evidence_id';
 const {error}=await client.from(table).insert(row);
 if(error){if(error.code!=='23505')throw Error(error.message);
 const existing=await data(client.from(table).select('*').eq(key,row[key]).single());
 if(!Object.entries(row).every(([k,v])=>existing[k]===v))throw Error('Já existe uma avaliação. Atualize o histórico.');
 }
}
function run(query){
 return new Promise((resolve,reject)=>{
 const w=new Worker('reservas-worker.js');const finish=(error,value)=>{clearTimeout(timer);w.terminate();error?reject(Error(error)):resolve(value)};
 const timer=setTimeout(()=>finish('Execução interrompida. Verifique a conexão e simplifique a consulta.'),30000);
 w.onmessage=({data})=>finish(data.error,data.value);w.onerror=()=>finish('Falha ao carregar o laboratório SQL.');w.postMessage({query,rows});
 });
}
function lesson(){
 draftKey='cq-bncc-rascunho-'+(demo?'demo-':'')+student;
 const draft=read(draftKey,{});token=draft.token||crypto.randomUUID();
 const latest=history[0],feedback=reviews.find(f=>f.evidence_id===latest?.id);
 $('#work').innerHTML='<section><h2>O que vou aprender</h2><p>Vou usar SQL para comparar as reservas de novembro de 2026 e explicar à secretaria como os cancelamentos mudam a conclusão.</p><h3>O que já consegui demonstrar</h3><p>'+state(latest)+'</p><h3>O que preciso revisar</h3><p>'+esc(feedback?.retry||'Compare os totais antes e depois de filtrar o mês e o status.')+'</p></section>'+
 '<h2>Conteúdo · O pedido da secretaria</h2><p>A secretaria quer distribuir os horários conforme a demanda. Investigue qual espaço teve mais reservas confirmadas no mês. Os dados abaixo são fictícios.</p><table><caption>Tabela reservas</caption><thead><tr><th>espaco</th><th>dia</th><th>status</th></tr></thead><tbody>'+rows.map(r=>'<tr>'+r.map(v=>'<td>'+v+'</td>').join('')+'</tr>').join('')+'</tbody></table>'+
 '<h2>Exercício guiado</h2><p>Em dupla, separe no papel as linhas de novembro. Faça duas contagens por espaço, primeiro com todos os status e depois só com as confirmadas.</p><button id="guided">Executar contagem inicial por espaço</button><pre id="initial" aria-live="polite"></pre>'+
 '<h2>Quiz</h2><label>Para medir a demanda confirmada de novembro, quais linhas entram?<select id="quiz"><option value="">Escolha</option><option>Todas as reservas</option><option>Somente confirmadas do mês</option><option>Confirmadas de qualquer mês</option></select></label><p id="quizResult" role="status"></p>'+
 '<h2>Prática · Relatório para a secretaria</h2><p>Escreva a consulta, teste uma variação e comunique o espaço líder, a quantidade e por que o resultado muda ao incluir cancelamentos.</p><details><summary>Dicas da Profª Joanne</summary><p>Use WHERE para selecionar mês e status. Agrupe por espaco com GROUP BY e ordene a contagem. Confira sua resposta com as linhas da tabela.</p></details>'+
 '<label>Minha consulta SQL<textarea maxlength="12000" id="sql"></textarea></label><button id="run">Testar minha consulta</button><pre id="result" aria-live="polite"></pre><label>Minha interpretação para a secretaria<textarea maxlength="5000" id="why"></textarea></label><button id="send">Enviar evidência</button><h2>Evolução entre tentativas</h2>'+historyHTML(history);
 $('#sql').value=draft.sql??latest?.query_text??'SELECT espaco, COUNT(*) FROM reservas GROUP BY espaco;';
 $('#why').value=draft.why??latest?.explanation??'';lastSQL='';output='';
 const save=()=>{localStorage.setItem(draftKey,JSON.stringify({token,sql:$('#sql').value,why:$('#why').value}));};
 $('#sql').oninput=$('#why').oninput=save;
 $('#quiz').onchange=e=>$('#quizResult').textContent=e.target.selectedIndex===2?'Isso! Os dois filtros delimitam a pergunta.':'Confira o mês e a situação de cada reserva.';
 $('#guided').onclick=async()=>{try{$('#initial').textContent=await run("SELECT espaco,COUNT(*) FROM reservas WHERE dia LIKE '2026-11-%' GROUP BY espaco");}catch(e){msg(e.message)}};
 $('#run').onclick=async()=>{const q=$('#sql').value;try{const v=await run(q);lastSQL=q;output=v;$('#result').textContent=v;msg('Consulta executada.')}catch(e){lastSQL='';msg(e.message)}};
 $('#send').onclick=async e=>{const b=e.currentTarget;b.disabled=true;try{save();if(lastSQL!==$('#sql').value||!output||!$('#why').value.trim())throw Error('Teste a versão atual da consulta e escreva sua interpretação.');
 await persist('history',{id:token,alignment:'reservas',query_text:lastSQL,result_text:output,explanation:$('#why').value});localStorage.removeItem(draftKey);await load();msg('Evidência enviada.')}catch(err){msg(err.message+' Seu texto permanece no formulário.')}finally{b.disabled=false}};
}
function select(label,id,options){return '<label>'+label+'<select id="'+id+'"><option value="">Todas</option>'+options.map(([v,t])=>'<option value="'+esc(v)+'">'+esc(t)+'</option>').join('')+'</select></label>'}
function panel(){
 $('#work').innerHTML='<h2>Painel da professora</h2>'+select('Turma','class',classList.map(c=>[c.id,c.name]))+select('Trilha','track',[['dados','Banco de Dados']])+select('Unidade','unit',[['8','Projeto final da secretaria']])+select('Habilidade','skill',[['EM13CO12','EM13CO12 · Análise de dados']])+'<p>O piloto avalia a consulta e a interpretação nesta tarefa. Pontos e ofensiva indicam participação.</p><div id="people"></div>';
 function list(){
 const members=roster.filter(n=>!$('#class').value||n.class_id==$('#class').value);
 $('#people').innerHTML=members.map(n=>{const entries=history.filter(e=>e.student_id===n.student_id),e=entries[0];return '<section><h3>'+esc(n.display_name)+' · '+state(e)+'</h3>'+historyHTML(entries)+(e&&state(e)==='Aguardando avaliação'?'<form data-id="'+esc(e.id)+'"><p>Consulta: selecionou o período e o status, agrupou por espaço e comparou as contagens?</p><p>Interpretação: comunicou o resultado correto e justificou inclusões, exclusões e o efeito dos cancelamentos?</p>'+['construction','interpretation'].map((k,i)=>'<label>'+['Construção da consulta','Interpretação dos dados'][i]+'<select name="'+k+'" required><option value="">Avaliar</option><option>Autonomia</option><option>Apoio</option></select></label>').join('')+'<label>Devolutiva<textarea name="note" required maxlength="3000"></textarea></label><label>Atividade de retomada ou aprofundamento<textarea name="retry" required maxlength="3000"></textarea></label><button>Registrar avaliação</button></form>':'')+'</section>'}).join('')||'<p>Nenhum estudante vinculado.</p>';
 $('#people').querySelectorAll('form').forEach(f=>f.onsubmit=async ev=>{ev.preventDefault();const b=f.querySelector('button');b.disabled=true;try{await persist('reviews',{evidence_id:f.dataset.id,...Object.fromEntries(new FormData(f))});await load();msg('Avaliação registrada.')}catch(err){msg(err.message)}finally{b.disabled=false}});
 }
 $('#work').querySelectorAll('select').forEach(s=>s.onchange=list);list();
}
async function start(){
 if(demo){
 $('#account').innerHTML='<p>Demonstração com perfis fictícios. As produções ficam neste navegador. Use o mesmo aparelho para alternar entre estudante e professora.</p><label>Perfil de revisão<select id="role"><option>Lia</option><option>Rui</option><option>Professora</option></select></label>';
 const switchRole=()=>{student=$('#role').value;teacher=student==='Professora';msg('');load().catch(e=>msg(e.message))};
 $('#role').onchange=switchRole;switchRole();return;
 }
 $('#account').innerHTML='<a href="?demo=1">Abrir demonstração com perfis fictícios</a>';
 const user=await getUser();if(!user){msg('Entre pelo perfil do CodeQuest para usar sua conta.');return}
 student=user.id;teacher=await isTeacher();client=await getClient();await load();
}
start().catch(e=>msg('Falha ao carregar: '+e.message));
