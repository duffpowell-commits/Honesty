const fs=require('fs'),zlib=require('zlib');
for (const f of process.argv.slice(2)){const b=fs.readFileSync(f);const sz=b.readUInt32LE(8);
 let body=b.subarray(12); if(sz>0) body=zlib.zstdDecompressSync(body);
 const h=Buffer.alloc(8); b.copy(h,0,0,8); fs.writeFileSync(f+'.raw',Buffer.concat([h,body]));}
