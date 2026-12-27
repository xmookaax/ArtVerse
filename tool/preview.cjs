// Serve only the compiled Flutter web bundle on the loopback interface.
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname,'../build/web');
const mime={'.html':'text/html','.js':'application/javascript','.mjs':'application/javascript','.wasm':'application/wasm','.json':'application/json','.jpg':'image/jpeg','.png':'image/png','.ttf':'font/ttf','.otf':'font/otf'};
http.createServer((req,res)=>{
  let file;
  try {
    const url=new URL(req.url,'http://localhost');
    file=path.resolve(root,'.'+decodeURIComponent(url.pathname==='/'?'/index.html':url.pathname));
    if (!file.startsWith(root+path.sep)||!fs.statSync(file).isFile()) throw Error();
  } catch { res.writeHead(404);res.end();return; }
  res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');
  res.setHeader('Cache-Control','no-store');
  fs.createReadStream(file).on('error',()=>res.destroy()).pipe(res);
}).listen(48232,'127.0.0.1',()=>console.log('ArtVerse http://127.0.0.1:48232'));


