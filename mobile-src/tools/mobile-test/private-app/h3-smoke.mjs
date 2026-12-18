import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {createPrivateKey,generateKeyPairSync} from 'node:crypto';
import tls from 'node:tls';
import {connect,listen} from 'node:quic';

const deadline=setTimeout(() => {throw new Error('HTTP/3 round trip timed out');},45000);
const key=createPrivateKey(await readFile(new URL('../private-cert/key.pem',import.meta.url)));
const cert=await readFile(new URL('../private-cert/cert.pem',import.meta.url));
const sessions=new Set();
async function collect(stream) {
  const chunks=[];
  for await (const batch of stream) for (const chunk of batch) chunks.push(Buffer.from(chunk));
  return Buffer.concat(chunks);
}
function localECHConfigList() {
  const {publicKey}=generateKeyPairSync('x25519');
  const key=publicKey.export({type:'spki',format:'der'}).subarray(-32);
  const name=Buffer.from('localhost');
  const content=Buffer.concat([
    Buffer.from([1,0,32,0,32]),key,
    Buffer.from([0,4,0,1,0,1,0,name.length]),name,Buffer.from([0,0]),
  ]);
  return Buffer.concat([
    Buffer.from([0,content.length+4,0xfe,0x0d,0,content.length]),content,
  ]);
}
const endpoint=await listen(session => {
  sessions.add(session);
  session.onstream=async stream => {
    const input=await collect(stream);
    assert.ok(['GET','POST'].includes(stream.headers[':method']));
    const body=stream.headers[':method']==='POST' ? input : Buffer.from('h3-中文-ok');
    stream.sendHeaders({':status':200,'content-type':'application/octet-stream'});
    stream.setBody(body);
  };
},{alpn:['h3'],sni:{'*':{keys:[key],certs:[cert]}},onheaders:function(headers){
  assert.equal(headers[':authority'],'localhost');
}});
assert.equal(tls.ECH_SUPPORTED,true,'OpenSSL 4.1 ECH must be exposed');
let client;
try {
  const options={alpn:'h3',servername:'localhost',ca:[cert],verifyPeer:'strict'};
  client=await connect(endpoint.address,options);
  const opened=await client.opened;
  assert.equal(opened.protocol,'h3');
  for(const [method,body] of [['GET',undefined],['POST',Buffer.from('弹幕 H3 '.repeat(4096))]]) {
    const stream=await client.createBidirectionalStream({
      headers:{':method':method,':path':'/smoke',':scheme':'https',':authority':'localhost'},
      ...(body===undefined?{}:{body}),
      onheaders(headers){assert.equal(headers[':status'],200);}
    });
    assert.deepEqual(await collect(stream),body ?? Buffer.from('h3-中文-ok'));
    await stream.closed;
  }
  const echProbe=await connect(endpoint.address,{...options,echConfigList:localECHConfigList()});
  try {
    // QUIC CRYPTO_ERROR (0x100) plus the TLS ech_required alert (121).
    await assert.rejects(echProbe.opened,{code:'ERR_QUIC_TRANSPORT_ERROR',errorCode:0x179n},
      'QUIC ECH must not fall back to plaintext SNI');
  } finally {await echProbe.close().catch(()=>{});}
  console.log('PRIVATE_APP_H3_OK');
} finally {
  if(client) await client.close();
  for(const session of sessions) await session.close();
  await endpoint.close();
  clearTimeout(deadline);
}
