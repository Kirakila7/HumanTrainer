const { spawn, execFileSync } = require("node:child_process");
const { mkdtempSync, rmSync } = require("node:fs");
const path = require("node:path");
const os = require("node:os");
const assert = require("node:assert/strict");
const folder = mkdtempSync(path.join(os.tmpdir(),"ht-mock-"));
const probe=path.join(folder,"probe");
process.on("exit",()=>rmSync(folder,{recursive:true,force:true}));
execFileSync("swiftc",["-target",os.machine()+"-apple-macosx13.0","Language.swift","Dialogue.swift","ModelProbe.swift","-o",probe],{cwd:__dirname});
let calls=0;
const server = require("node:http").createServer(async (req,res)=>{
  let raw="";
  for await(const chunk of req)raw+=chunk;
  calls++;
  if(req.url==="/redirect"){res.writeHead(307,{Location:"/leak"});res.end();return;}
  const messages=req.url==="/messages";
  assert(messages||req.url==="/chat");
  assert.equal(req.headers[messages?"x-api-key":"authorization"],messages?"unit-test-token":"Bearer unit-test-token");
  assert.equal(raw.includes("local-only-test"),messages);
  assert.equal(JSON.parse(raw).model,"test");
  res.end(JSON.stringify(messages?{content:[{type:"text",text:"hello"}]}:{choices:[{message:{content:"hello"}}]}));
});
server.listen(0,"127.0.0.1",()=>{
  const test=spawn(probe,[String(server.address().port)],{stdio:"inherit"});
  test.on("exit",code=>{server.close();assert.equal(code,0);assert.equal(calls,4)});
});
