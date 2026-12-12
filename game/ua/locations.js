// Initial Ukrainian fishing locations. Coordinates are approximate gameplay anchors.
export const UA_LOCATIONS = [
  {
    id:"horyn_oleksandriia", name:"Річка Горинь — біля Олександрії",
    region:"Рівненська область", waterType:"річка", engineEnvironment:"river",
    coordinates:{lat:50.72, lon:26.17}, unlockedByDefault:true,
    current:"помірна", banks:["лука","верби","очерет","піщаний берег"],
    spots:[
      {id:"quiet_bay",name:"Тиха затока",depthM:[0.5,2.2],cover:["очерет","трава"],species:["perch","crucian","tench","carp"]},
      {id:"river_bend",name:"Річковий поворот",depthM:[1.2,3.8],cover:["корчі","підмитий берег"],species:["pike","chub","asp","perch"]},
      {id:"deep_hole",name:"Глибока яма",depthM:[3,7],cover:["русло","корчі"],species:["catfish","zander","bream","pike"]}
    ],
    fishTable:[["pike",13],["perch",19],["zander",8],["catfish",4],["carp",12],["bream",14],["tench",5],["crucian",13],["asp",5],["chub",7]]
  },
  {id:"dnipro_kaniv",name:"Дніпро — Канів",region:"Черкаська область",waterType:"водосховище",engineEnvironment:"lake",unlockedByDefault:false,unlockLevel:3},
  {id:"desna",name:"Десна — Чернігівщина",region:"Чернігівська область",waterType:"річка",engineEnvironment:"river",unlockedByDefault:false,unlockLevel:5},
  {id:"southern_bug",name:"Південний Буг",region:"Миколаївська область",waterType:"річка",engineEnvironment:"river",unlockedByDefault:false,unlockLevel:7}
];
