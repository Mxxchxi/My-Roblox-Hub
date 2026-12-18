import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {initializeTestEnvironment,assertSucceeds,assertFails} from '@firebase/rules-unit-testing';

test('APL Vault database permission and snapshot contracts', {timeout:60000}, async()=>{
  const env=await initializeTestEnvironment({
    projectId:'demo-apl-vault',
    database:{host:'127.0.0.1',port:9000,rules:readFileSync(new URL('./database.rules.json',import.meta.url),'utf8')}
  });
  try{
    await env.clearDatabase();
    await env.withSecurityRulesDisabled(async ctx=>{
      await ctx.database().ref('private').set({sender:'sender-test',reader:'reader-test'});
    });
    const sender=env.authenticatedContext('sender-test').database();
    const reader=env.authenticatedContext('reader-test').database();
    const other=env.authenticatedContext('other-test').database();
    const anonymous=env.unauthenticatedContext().database();
    const stamp={'.sv':'timestamp'};
    const report=(value,slot='0',item='Blue Gems')=>({
      'accounts/Player_1/seen':stamp,
      ['accounts/Player_1/items/'+item]:{v:value,t:stamp},
      ['history/Player_1/'+slot]:{seen:stamp,items:{[item]:value}}
    });
    await assertFails(anonymous.ref('apl').once('value'));
    await assertFails(other.ref('apl').once('value'));
    await assertFails(sender.ref('apl').once('value'));
    await assertFails(reader.ref('private').once('value'));
    await assertFails(other.ref('private/sender').set('other-test'));
    await assertFails(reader.ref('apl').update(report(42)));
    await assertFails(other.ref('apl').update(report(42)));
    await assertSucceeds(sender.ref('apl').update(report(42)));
    const first=(await assertSucceeds(reader.ref('apl/accounts/Player_1').once('value'))).val();
    assert.equal(first.items['Blue Gems'].v,42);
    assert.equal(first.items['Blue Gems'].t,first.seen);
    await assertSucceeds(sender.ref('apl').update(report(5,'1','TAIYAKI')));
    const second=(await reader.ref('apl/accounts/Player_1').once('value')).val();
    assert.equal(second.items['Blue Gems'].v,42);
    assert.equal(second.items.TAIYAKI.v,5);
    await assertSucceeds(sender.ref('apl').update({'accounts/Player_1/seen':stamp}));
    await assertFails(sender.ref('apl').update(report(-1,'2')));
    await assertFails(sender.ref('apl').update(report(1.5,'2')));
    await assertFails(sender.ref('apl').update(report(1,'2016')));
    await assertFails(sender.ref('apl').update(report(1,'2','Unknown')));
    await assertFails(sender.ref('apl').update({'accounts/Player_1/seen':1}));
    await assertFails(sender.ref('apl/accounts/Player_1').remove());
    const hist=(await reader.ref('apl/history/Player_1').orderByChild('seen').limitToLast(12).once('value')).val();
    assert.equal(hist['0'].items['Blue Gems'],42);
    assert.equal(hist['1'].items.TAIYAKI,5);
    assert.equal(Object.keys(hist).length,2);
  }finally{await env.cleanup();}
});
