(function(){
"use strict";
var DEALS=window.DEALS||[];
var META=window.META||{label:"Dec 11, 2026"};
document.getElementById("refreshed").textContent="Last refreshed: "+META.label+(META.version?" · v"+META.version:"");
var $=function(id){return document.getElementById(id)};
var money=function(n){return "$"+Number(n).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2})};
var esc=function(s){return String(s==null?"":s).replace(/[&<>"']/g,function(c){return{"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]})};
var favs={};try{favs=JSON.parse(localStorage.getItem("cf-favs")||"{}")}catch(e){}
var state={tier:0,dist:99,tab:"best40"};
DEALS.forEach(function(d){if(!d.retailer)d.retailer="Home Depot"});
function saveFavs(){try{localStorage.setItem("cf-favs",JSON.stringify(favs))}catch(e){}}
function key(d){return d.store+"|"+d.internet}
function bestPerProduct(rows){var m={};rows.forEach(function(d){var c=m[d.internet];if(!c||d.clearance<c.clearance||(d.clearance===c.clearance&&(d.dist<c.dist||(d.dist===c.dist&&(d.stock||0)>(c.stock||0)))))m[d.internet]=d});return Object.keys(m).map(function(k){return m[k]})}
/* header stats */
var uniq={};DEALS.forEach(function(d){uniq[d.internet]=1});
var stores={};DEALS.forEach(function(d){stores[d.store]=1});
var maxSave=Math.max.apply(null,DEALS.map(function(d){return d.save}));
$("stats").innerHTML=
 '<div class="stat"><b>'+DEALS.length+'</b><span>clearance deals</span></div>'+
 '<div class="stat"><b>'+Object.keys(uniq).length+'</b><span>unique products</span></div>'+
 '<div class="stat"><b>'+DEALS.filter(function(d){return d.pct>=60}).length+' ★</b><span>at ≥60% off</span></div>'+
 '<div class="stat"><b>'+money(maxSave)+'</b><span>biggest $ saving</span></div>';
/* filter options */
Object.keys(stores).sort().forEach(function(s){var o=document.createElement("option");o.value=s;o.textContent=s;$("store").appendChild(o)});
var cats={};DEALS.forEach(function(d){cats[d.cat]=1});
Object.keys(cats).sort().forEach(function(s){var o=document.createElement("option");o.value=s;o.textContent=s;$("cat").appendChild(o)});
/* tabs: Best overall >=40% first, then All, then one per store */
var tabDefs=[{id:"best40",label:"★ Best overall ≥40%"},{id:"all",label:"All deals"}];
Object.keys(stores).sort(function(a,b){
 var da=Math.min.apply(null,DEALS.filter(function(d){return d.store===a}).map(function(d){return d.dist}));
 var db=Math.min.apply(null,DEALS.filter(function(d){return d.store===b}).map(function(d){return d.dist}));
 return da-db||a.localeCompare(b);
}).forEach(function(st){
 var n=DEALS.filter(function(d){return d.store===st}).length;
 tabDefs.push({id:"store:"+st,label:st+" ("+n+")"});
});
function renderTabs(){
 $("tabs").innerHTML=tabDefs.map(function(t){
  return '<button role="tab" data-tab="'+esc(t.id)+'" class="'+(state.tab===t.id?"on":"")+'" aria-selected="'+(state.tab===t.id)+'">'+esc(t.label)+'</button>';
 }).join("");
}
$("tabs").addEventListener("click",function(e){
 var b=e.target.closest("[data-tab]");if(!b)return;
 state.tab=b.getAttribute("data-tab");renderTabs();render();
});
function filtered(){
 var q=$("q").value.trim().toLowerCase(),st=$("store").value,ct=$("cat").value;
 var rows=DEALS.filter(function(d){
  if(state.tab==="best40"&&d.pct<40)return false;
  if(state.tab.indexOf("store:")===0&&d.store!==state.tab.slice(6))return false;
  if(st&&d.store!==st)return false;
  if(ct&&d.cat!==ct)return false;
  if(state.tier===60&&d.pct<60)return false;
  if(state.tier===50&&d.pct<50)return false;
  if(state.tier===-50&&d.pct>=50)return false;
  if(d.dist>state.dist)return false;
  if($("low").checked&&!(d.stock!=null&&d.stock<=2))return false;
  if($("favonly").checked&&!favs[key(d)])return false;
  if(q){var hay=(d.name+" "+d.retailer+" "+d.store+" "+d.cat+" "+d.model+" "+d.sku+" "+d.internet).toLowerCase();var toks=q.split(/\s+/);for(var i=0;i<toks.length;i++)if(hay.indexOf(toks[i])<0)return false}
  return true;
 });
 if($("best").checked)rows=bestPerProduct(rows);
 var s=$("sort").value;
 rows.sort(function(a,b){
  if(s==="save")return b.save-a.save||b.pct-a.pct;
  if(s==="price")return a.clearance-b.clearance;
  if(s==="dist")return a.dist-b.dist||b.pct-a.pct;
  if(s==="stock")return (b.stock||0)-(a.stock||0)||b.pct-a.pct;
  return b.pct-a.pct||b.save-a.save;
 });
 return rows;
}
function card(d){
 var gold=d.pct>=60,steep=d.pct>=50,fav=!!favs[key(d)];
 return '<article class="card'+(gold?" gold":steep?" steep":"")+'" data-k="'+esc(key(d))+'" tabindex="0">'+
 '<div class="thumb"><img loading="lazy" src="'+esc(d.img)+'" alt="'+esc(d.name)+'" onerror="this.style.opacity=0.15">'+
 '<span class="badge'+(gold?" gold":"")+'">'+(gold?"★ ":"")+d.pct.toFixed(1)+'% off</span>'+
 '<button class="star'+(fav?" on":"")+'" data-star="'+esc(key(d))+'" aria-label="Shortlist">'+(fav?"★":"☆")+'</button></div>'+
 '<div class="body"><div class="cat">'+esc(d.cat)+'</div><div class="name">'+esc(d.name)+'</div>'+
 '<div class="price"><b>'+money(d.clearance)+'</b><s>'+money(d.regular)+'</s><span class="save">Save '+money(d.save)+'</span></div>'+
 '<div class="meta2"><strong>'+esc(d.store)+'</strong> · '+(d.dist===0?"home store":d.dist.toFixed(2)+" mi")+'<br>'+
 (d.stock==null?'<span>Qty not shown — check store</span>':'<span class="'+(d.stock<=2?"stock-low":"")+'">Qty '+d.stock+' in stock'+(d.stock<=2?" — call first":"")+'</span>')+' · '+esc(d.loc)+(d.rating?" · ★ "+esc(d.rating):"")+'</div>'+
 '<div class="ids">Model '+esc(d.model)+' · Internet #'+esc(d.internet)+(d.sku?" · SKU "+esc(d.sku):"")+'</div>'+
 '<a class="btn" href="'+esc(d.url)+'" target="_blank" rel="noopener">View at '+esc(d.retailer)+'</a></div></article>';
}
function render(){
 var rows=filtered();
 $("grid").innerHTML=rows.map(card).join("");
 $("empty").hidden=rows.length>0;
 $("count").textContent="Showing "+rows.length+" of "+DEALS.length+" deals · "+Object.keys(stores).length+" stores";
 var favRows=DEALS.filter(function(d){return favs[key(d)]});
 if(favRows.length){
  var c=favRows.reduce(function(a,d){return a+d.clearance},0),r=favRows.reduce(function(a,d){return a+d.regular},0);
  $("shortlist").textContent="★ Shortlist: "+favRows.length+" · "+money(c)+" vs "+money(r)+" (save "+money(r-c)+")";
 }else $("shortlist").textContent="";
}
function detail(d){
 var same=DEALS.filter(function(x){return x.internet===d.internet}).sort(function(a,b){return a.clearance-b.clearance||a.dist-b.dist});
 var rows=same.map(function(x){return "<tr><td><strong>"+esc(x.store)+"</strong><br>"+(x.dist===0?"home store":x.dist.toFixed(2)+" mi")+"</td><td>"+money(x.clearance)+"</td><td>"+x.pct.toFixed(1)+"%</td><td>"+x.stock+"</td><td>"+esc(x.loc)+"</td></tr>"}).join("");
 $("detail").innerHTML='<img class="hero" src="'+esc(d.img)+'" alt="'+esc(d.name)+'">'+
 '<div class="cat" style="margin-top:12px">'+esc(d.cat)+'</div><h2 style="margin:4px 0">'+esc(d.name)+'</h2>'+
 '<div class="price"><b>'+money(d.clearance)+'</b><s>'+money(d.regular)+'</s><span class="save">Save '+money(d.save)+' ('+d.pct.toFixed(1)+'%)</span></div>'+
 '<p class="meta2">Model '+esc(d.model)+' · Internet #'+esc(d.internet)+(d.sku?" · Store SKU "+esc(d.sku):"")+(d.rating?" · Rating ★ "+esc(d.rating):"")+(d.note?"<br>"+esc(d.note):"")+'</p>'+
 '<h3>Where it is on clearance</h3><table><thead><tr><th>Store</th><th>Price</th><th>Off</th><th>Stock</th><th>Location</th></tr></thead><tbody>'+rows+'</tbody></table>'+
 '<a class="btn" href="'+esc(d.url)+'" target="_blank" rel="noopener">View at '+esc(d.retailer)+'</a>'+
 '<p class="meta2">Checked '+esc(META.label)+'. In-store clearance only — call the store with the Internet # to confirm stock before driving.</p>';
 $("modal").hidden=false;
}
$("grid").addEventListener("click",function(e){
 var star=e.target.closest("[data-star]");
 if(star){e.stopPropagation();var k=star.getAttribute("data-star");if(favs[k])delete favs[k];else favs[k]=1;saveFavs();render();return}
 if(e.target.closest("a"))return;
 var c=e.target.closest(".card");if(!c)return;
 var d=DEALS.filter(function(x){return key(x)===c.getAttribute("data-k")})[0];if(d)detail(d);
});
$("close").addEventListener("click",function(){$("modal").hidden=true});
$("modal").addEventListener("click",function(e){if(e.target===$("modal"))$("modal").hidden=true});
document.addEventListener("keydown",function(e){if(e.key==="Escape")$("modal").hidden=true});
["q","store","cat","sort","best","low","favonly"].forEach(function(id){$(id).addEventListener("input",render);$(id).addEventListener("change",render)});
function chips(id,attr,parse){$(id).addEventListener("click",function(e){var b=e.target.closest("button");if(!b)return;Array.prototype.forEach.call($(id).children,function(x){x.classList.remove("on")});b.classList.add("on");state[attr]=parse(b.getAttribute("data-"+attr));render()})}
chips("tier","tier",Number);chips("dist","dist",Number);
function reset(){$("q").value="";$("store").value="";$("cat").value="";$("sort").value="pct";$("best").checked=false;$("low").checked=false;$("favonly").checked=false;state={tier:0,dist:99,tab:"best40"};renderTabs();
 Array.prototype.forEach.call($("tier").children,function(x,i){x.classList.toggle("on",i===0)});
 Array.prototype.forEach.call($("dist").children,function(x,i){x.classList.toggle("on",i===0)});render()}
$("reset").addEventListener("click",reset);$("reset2").addEventListener("click",reset);
renderTabs();render();
})();
