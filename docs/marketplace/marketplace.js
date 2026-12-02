'use strict';
const cards=[...document.querySelectorAll('#catalog article')];
document.querySelector('#search').addEventListener('input',event=>{const q=event.target.value.toLowerCase();for(const card of cards)card.hidden=!card.textContent.toLowerCase().includes(q);});
for(const card of cards){card.querySelector('button').addEventListener('click',async()=>{const field=card.querySelector('textarea'),status=card.querySelector('.status');try{await navigator.clipboard.writeText(field.value);status.textContent='Copied.';}catch{field.focus();field.select();status.textContent='Use your browser’s copy command.';}});}
