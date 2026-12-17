// A short filtered noise burst with a fast attack. No external samples.
const fs = require("node:fs");
const n = 14400, b = Buffer.alloc(44 + n * 2);
b.write("RIFF"); b.writeUInt32LE(36+n*2,4); b.write("WAVEfmt ",8);
b.writeUInt32LE(16,16); b.writeUInt16LE(1,20); b.writeUInt16LE(1,22);
b.writeUInt32LE(48000,24); b.writeUInt32LE(96000,28);
b.writeUInt16LE(2,32); b.writeUInt16LE(16,34);
b.write("data",36); b.writeUInt32LE(n*2,40);
let seed=77, prev=0;
for(let i=0;i<n;i++){
  seed=(seed*16807)%2147483647;
  const t=i/n, amp=t<0.54 ? t*0.16 : 0.55*Math.exp(-18*(t-0.54));
  prev=prev*0.5+(seed/2147483647-0.5);
  b.writeInt16LE(Math.round(prev*amp*32767),44+2*i);
}
fs.writeFileSync(process.argv[2],b);
