-- BASH must trust current GMCP wield slots without requiring probes.
getEpoch=function()return 100 end
local E=dofile('combat_v2/earthcaller.lua')
local s={
 connected=true,mode='BASH',target_generation=1,
 player={class='Earthcaller',hp=100,afflictions={},mounted=false},
 target={name='903',earth_evidence={source='offline-fixture',generation=1,room=1,at=100,
  protected=false,loyal=false,eligible=true,kind='npc',player=false}},
 room={id=1,items={['903']={id='903',name='a skittering azure eld',attrib='mV',icon='monster'}}},
 class_observations={session='fixture',epoch=1,sequence=1,contracts={}},
 earthcaller={epoch=1,status={class='earthcaller',session='fixture',epoch=1},
  skills={subjugation={epoch=1,known={quash=true}}},resources={},effects={}}
}
local function vitals(raw,seq)
 local record={source='Char.Vitals',at=100,seq=seq or 1,session='fixture',epoch=1}
 E.observe(s,'Char.Vitals',raw,record)
 assert(s.earthcaller.native and s.earthcaller.native.wield.left and s.earthcaller.native.wield.right,'GMCP Vitals wield slots recorded')
end
vitals({left_arm='1',right_arm='1',wield_left='crozier488176',wield_right='shield507590'})
local a=E.choose(s)
assert(a.command=='QUASH 903','current GMCP hands must admit BASH without inventory/probe')

-- Aetolia/Mudlet may expose the same explicit hand identity as a descriptive
-- string instead of the compact kind+ID token.
vitals({left_arm='1',right_arm='1',wield_left='a calcified crozier (488176)',wield_right='a cavalry shield (507590)'})
a=E.choose(s)
assert(a.command=='QUASH 903','descriptive GMCP wield slots must admit the same BASH loadout')

-- Aetolia's documented live keys are leftarm/rightarm and
-- leftwield/rightwield with separate display-name fields.
vitals({left_arm=nil,right_arm=nil,leftarm='1',rightarm='1',wield_left=nil,wield_right=nil,
 leftwield='488176',leftwield_name='a calcified crozier',
 rightwield='507590',rightwield_name='a cavalry shield'})
a=E.choose(s)
assert(a.command=='QUASH 903','documented Aetolia live wield keys must admit BASH')

s.earthcaller.native.wield.left={token='empty',record={source='Char.Vitals',epoch=1}}
a=E.choose(s)
assert(a.command=='QUASH 903','BASH must attempt through incomplete GMCP equipment instead of freezing')

-- After a class/session reset, unique inventory identities can restore the
-- required hands even though the old verified loadout was intentionally lost.
local n=s.earthcaller.native
n.inventory={at=100};n.items={['488176']={name='a calcified crozier'},['507590']={name='a cavalry shield'}}
a=E.choose(s)
assert(a.command=='WIELD 488176 LEFT','unique inventory weapon must recover a missing GMCP hand')

-- A previously verified BASH loadout survives a wrong item in one hand and
-- actively replaces it instead of deleting the recovery intent and freezing.
s.class_observations.version=1;s.class_observations.observer_version=1
s.class_observations.life=1;s.class_observations.character='Tester'
s.earthcaller.observer={version=1,observer=1,adapter=E.version,session='fixture',life=1,epoch=1}
n.inventory={at=100};n.items={['488176']={name='a calcified crozier'},['507590']={name='a cavalry shield'}}
n.probes={['488176']={label='a calcified crozier',bound='Tester',type='Magic'}}
n.wield.left={kind='sword',id='1',token='sword1',record={source='Char.Vitals',epoch=1}}
n.wield.right={kind='shield',id='507590',token='shield507590',record={source='Char.Vitals',epoch=1}}
n.loadout={weapon_id='488176',shield_id='507590',weapon_label='a calcified crozier',shield_label='a cavalry shield',
 weapon_side='left',shield_side='right',left={kind='crozier',id='488176',token='crozier488176'},
 right={kind='shield',id='507590',token='shield507590'}}
a=E.choose(s)
assert(a.command=='WIELD 488176 LEFT','wrong BASH hand item must be replaced from verified loadout')

-- Live Quash uses a flavor receipt rather than the synthetic "You use" line.
s.mode='BASH';s.target.name='903';s.target.earth_evidence={source='offline-fixture',generation=1,room=1,at=100,
 protected=false,loyal=false,eligible=true,kind='npc',player=false}
n.wield.left={kind='crozier',id='488176',token='crozier488176',record={source='Char.Vitals',epoch=1}}
local qa=E.choose(s);assert(qa.command=='QUASH 903','receipt fixture must issue Quash')
local issued={id='fixture:quash',class='Earthcaller',seq=10,
 scope={session='fixture',life=1,epoch=1},action=qa}
s.class_observations.life=1;s.class_observations.issued=issued
s.earthcaller.physical={action=qa,seq=10,epoch=1,session='fixture',life=1,scope_epoch=1,character='Tester',
 generation=1,target='903',room=1,label='a skittering azure eld',id=issued.id,issued=issued,
 dispatching=false,quash={seq=10,at=100,channel='balance',transport=true}}
local synthetic='You use Subjugation Quash on a skittering azure eld.'
local receipt='You arc an elegant crozier towards a skittering azure eld, barbarous slivers of calcified bone leaping from the weapon to viciously shred its skin.'
E.observe(s,'native.text',synthetic,{source='native.text',at=100,seq=11,session='fixture',epoch=1})
E.observe(s,'native.text',receipt,{source='native.text',at=100,seq=12,session='fixture',epoch=1})
assert(s.earthcaller.physical.quash.ack==11,'synthetic Quash receipt must acknowledge issued transport')
assert(s.earthcaller.physical.quash.flavor_ack==12,'exact live flavor receipt must pair with synthetic Quash receipt')
assert(not s.earthcaller.physical.unknown,'expected synthetic plus flavor Quash receipts must not poison continuation')
s.class_observations.issued=nil;s.earthcaller.physical=nil

-- The GMCP-only relaxation is BASH-scoped; PvP still requires strict proof.
s.mode='FULL_AUTO';s.target.name='Eld';s.target.earth_evidence={source='offline-fixture',generation=1,room=1,at=100,
 protected=false,loyal=false,eligible=true,kind='player',player=true}
a=E.choose(s)
assert(a.command==''and a.reason:match('fresh wielded bound calcified'),'PvP must not inherit BASH GMCP-only admission')
print('PASS Earthcaller GMCP BASH equipment admission')
