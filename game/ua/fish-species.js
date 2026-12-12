// Ukrainian freshwater fish roster for "Pryhody Dida Petra".
// Original project data; values are game-balance estimates, not biological records.
export const UA_FISH = [
  { id:"pike", name:"Щука", latin:"Esox lucius", family:"хижі", methods:["спінінг","живець"], seasons:["весна","літо","осінь"], depth:["мілководдя","бровка","яма"], sizeCm:[40,120], weightKg:[0.7,15], rarity:"рідкісна", fight:1.35, active:["світанок","сутінки"] },
  { id:"perch", name:"Окунь", latin:"Perca fluviatilis", family:"хижі", methods:["спінінг","поплавок"], seasons:["весна","літо","осінь","зима"], depth:["прибережжя","корчі"], sizeCm:[10,45], weightKg:[0.05,2.2], rarity:"звичайна", fight:0.75, active:["ранок","вечір"] },
  { id:"zander", name:"Судак", latin:"Sander lucioperca", family:"хижі", methods:["спінінг","донка"], seasons:["весна","літо","осінь"], depth:["русло","яма"], sizeCm:[40,100], weightKg:[0.8,10], rarity:"рідкісна", fight:1.25, active:["ніч","світанок"] },
  { id:"catfish", name:"Сом", latin:"Silurus glanis", family:"донні", methods:["донка","квок"], seasons:["літо","осінь"], depth:["глибока яма"], sizeCm:[50,200], weightKg:[1,50], rarity:"епічна", fight:1.8, active:["ніч"] },
  { id:"carp", name:"Короп", latin:"Cyprinus carpio", family:"мирні", methods:["фідер","коропова снасть"], seasons:["весна","літо","осінь"], depth:["тиха вода","затока"], sizeCm:[25,100], weightKg:[0.5,25], rarity:"незвичайна", fight:1.15, active:["ранок","вечір"] },
  { id:"bream", name:"Лящ", latin:"Abramis brama", family:"мирні", methods:["фідер","поплавок"], seasons:["весна","літо","осінь"], depth:["русло","бровка"], sizeCm:[20,65], weightKg:[0.2,6], rarity:"звичайна", fight:0.9, active:["ніч","світанок"] },
  { id:"tench", name:"Лин", latin:"Tinca tinca", family:"мирні", methods:["поплавок"], seasons:["весна","літо"], depth:["зарослі","мілководдя"], sizeCm:[15,55], weightKg:[0.1,3.5], rarity:"рідкісна", fight:1.0, active:["ранок"] },
  { id:"crucian", name:"Карась", latin:"Carassius carassius", family:"мирні", methods:["поплавок","фідер"], seasons:["весна","літо","осінь"], depth:["затока","мілководдя"], sizeCm:[10,40], weightKg:[0.05,2], rarity:"звичайна", fight:0.65, active:["ранок","вечір"] },
  { id:"asp", name:"Жерех", latin:"Leuciscus aspius", family:"хижі", methods:["спінінг"], seasons:["весна","літо","осінь"], depth:["перекат","поверхня"], sizeCm:[35,90], weightKg:[0.6,8], rarity:"рідкісна", fight:1.3, active:["світанок","вечір"] },
  { id:"chub", name:"Головень", latin:"Squalius cephalus", family:"хижі", methods:["спінінг","поплавок"], seasons:["весна","літо"], depth:["перекат","під кущами"], sizeCm:[20,60], weightKg:[0.2,4], rarity:"незвичайна", fight:1.05, active:["ранок","вечір"] }
];

export const UA_FISH_BY_ID = Object.fromEntries(UA_FISH.map(f => [f.id, f]));
