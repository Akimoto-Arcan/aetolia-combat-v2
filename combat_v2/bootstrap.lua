local reset_support=dofile(getMudletHomeDir()..'/combat_v2/operator_reset.lua')
local operator_reset_off=reset_support.intent(getMudletHomeDir()..'/combat_v2/')
local survival_reload_token
if combat_v2 and combat_v2.current and not combat_v2.survival_arbiter then
 local path=getMudletHomeDir().."/combat_v2/"
 local a=dofile(path.."survival.lua");local e=dofile(path.."bash_escape.lua");local b=dofile(path.."survival_boot.lua")
 local ok,why=a.preflight_initial(combat_v2,{passive_restock=e.passive_restock,terminal_globe=e.terminal_globe,readonly_supplies=b.readonly_supplies})
 if not ok then print("Reload refused: "..tostring(why));return end
end
if combat_v2 and combat_v2.survival_arbiter then
 local a=combat_v2.survival_arbiter
 if type(a.prepare_reload)~="function"then print("Reload refused: unknown survival authority");return end
 local token,why=a.prepare_reload(combat_v2)
 if not token then print("Reload refused: "..tostring(why));return end
 survival_reload_token=token
end
local root=getMudletHomeDir().."/combat_v2/"
if combat_v2 and combat_v2.emergency_numb and(combat_v2.emergency_numb.pending or combat_v2.emergency_numb.fault)then print("Reload refused: emergency commitment retained");return end
local convenience=dofile(root.."travel_boot.lua")
if combat_v2 and convenience.busy(combat_v2)then print("Reload refused: unresolved travel/inking retained");return end
combat_v2=combat_v2 or {};local c=combat_v2
if operator_reset_off then c.containers_refill_enabled=false;c.operator_abandoned_jobs=true end
-- Refresh only after the existing settled reload preflight/token above.
-- A retained survival-v1 table is not proof its raw-command policy is current.
local next_survival=dofile(root.."survival.lua")
if c.survival_module then
 local ok,why=next_survival.upgrade(c.survival_module,c,survival_reload_token)
 if not ok then print("Reload refused: "..tostring(why));return end
end
c.survival_module=next_survival
if c.tour_picker_boot then local ok,why=c.tour_picker_boot.detach(c);if not ok then print('Reload refused: '..tostring(why));return end end
if c.tour_boot then c.tour_boot.detach(c)end
for _,key in ipairs({"gmcp_handler","text_handler"}) do if c[key] then killAnonymousEventHandler(c[key]);c[key]=nil end end
for _,id in ipairs(c.handlers or {}) do killAnonymousEventHandler(id) end
for _,key in ipairs({"line_trigger","prompt_trigger","buff_prompt_trigger"}) do if c[key] then killTrigger(c[key]) end end
for _,key in ipairs({"alias","target_alias"}) do if c[key] then killAlias(c[key]) end end
for _,key in ipairs({"retry_timer","watch_timer","ih_timer","buff_timer"}) do if c[key] then killTimer(c[key]);c[key]=nil end end
c.state=dofile(root.."state.lua");c.current=c.state.upgrade(c.current)
if operator_reset_off then c.current.config.defense_enabled=false end
c.tracker=dofile(root.."tracker.lua");c.bashing=dofile(root.."bashing.lua");c.bashing.bind(c.state);c.mobs=dofile(root.."mobs.lua");c.bashing.bind_mobs(c.mobs)
c.areas=dofile(root.."areas.lua");c.bashing.bind_areas(c.areas);c.areas.invalidate(c.current);c.current.hunting.defensive_refresh=nil;c.current.hunting.preset=nil;c.current.hunting.area_auto_intent=nil;c.current.hunting.area_auto=nil;c.current.hunting.auto_certificate=nil
c.monk=dofile(root.."monk.lua");c.monk.bind(c.tracker)
local class_modules={Monk=c.monk}
for _,name in ipairs({"Wayfarer","Earthcaller","Infiltrator","Archivist","Shapeshifter"})do local k=name:lower();c[k]=dofile(root..k..".lua");class_modules[name]=c[k]end
c.class_router=dofile(root.."class_router.lua").new(class_modules)
c.class_observers=dofile(root.."class_observers.lua");c.class_observers.attach(c.current,class_modules)
c.combat_curatives=dofile(root.."combat_curatives.lua");c.combat_curatives.attach(c.current)
local function class_ingress(source,raw)
 local accepted=c.class_observers.ingress(c.current,source,raw)
 if accepted then
  c.combat_curatives.scope(c.current)
  local record=c.current.class_observations.cache[source]
  if record then c.combat_curatives.ingress(c.current,record)end
 end
 c.class_router.observe_defense(c.current,source)
 if c.survival_arbiter and c.survival_arbiter.settle then c.survival_arbiter.settle(c)end
 return accepted
end
c.events=dofile(root.."events.lua");c.events.bind(c.tracker)
c.runner_module=dofile(root.."runner.lua");c.curing=dofile(root.."curing.lua");c.gui=dofile(root.."gui.lua")
c.policy=dofile(root.."policy.lua");c.policy.init(c.current,gmcp or {});c.policy.bind_areas(c.areas);c.runner_module.bind_policy(c.policy.attack_allowed)
c.runner=c.runner_module.new(c.current,c.monk);c.runner_module.bind_classes(c.runner,c.class_router);c.cure=(c.cure and c.cure.status) and c.cure or c.curing.new()
c.walker=dofile(root.."walker.lua");c.walker.stop(c.current,"reload; walking disabled");c.walker.state(c.current).ask_on_bash=false;c.current.walker.enabled=false
local special_exits=dofile(root.."special_exits.lua")
c.special_exits=special_exits
if c.gui.hide_walk_prompt then c.gui.hide_walk_prompt()end
c.defense=dofile(root.."defense.lua");c.runner_module.bind_defense(c.defense.hold)
if c.defense.attach then c.defense.attach(c)end
c.defense.numb_bind(c)
c.mental=dofile(root.."mental.lua");c.mental.bind_defense(c.defense);local mental_disarmed=operator_reset_off or c.current.mental and c.current.mental.enabled==false;c.current.mental=nil;if mental_disarmed then c.mental.state(c.current).enabled=false end;c.current.config.pvp_stance=c.current.config.pvp_stance or "eagle";c.current.config.finish_stance=c.current.config.finish_stance or "cobra"
c.mode="OFF";c.current.mode="OFF";c.current.hunting.active=false;c.current.stop_reason=nil
local games_playing=c.minigames and c.minigames.playing
if c.minigames then c.minigames.stop("reload; minigames disabled")end
c.minigames=dofile(root.."minigames.lua").new(c,{send=function(command)return send(command,false)end},games_playing)
local function refresh() c.gui.refresh(c.current,c.runner,c.cure) end
-- Buff preparation/upkeep is separate from FIRSTAID's survival governor.
c.buffs=dofile(root.."buffs.lua");c.buffs.bind_classes(c.class_router,class_modules,dofile(root.."class_catalog.lua"),c.current);c.buffs.stop(c.current,"reload; upkeep disarmed");c.buff_class_seen=nil;c.buff_skill_seen=nil
-- Native affliction-priority framing must be validated by the native capture
-- owner. Defence priorities/DEF IDs are NEVER sensory policy evidence.
local function buff_now()return type(getEpoch)=="function"and getEpoch()or os.time()end
c.buff_sensory_source={requests={},serial=0}
function c.buff_sensory_revoke()
 local d=c.buff_sensory_source;d.policy=nil;d.audit=nil;d.frame=nil;d.complete=nil
 c.buffs.state(c.current).sensory_context=nil
end
function c.buff_sensory_policy(e)
 local d=c.buff_sensory_source;local b=c.buffs.state(c.current);local a=d.audit
 c.buff_sensory_revoke()
 if type(e)~="table"or e.valid_evidence~=true or e.source~="native_affliction_priority_list"or not a or e.request~=a.serial or e.class~=b.class or a.class~=b.class or buff_now()<a.at or buff_now()-a.at>12 or type(e.priorities)~="table"then return false end
 local p={};for _,k in ipairs({"blindness","deafness"})do
  local n=e.priorities[k];if type(n)~="number"or n%1~=0 or n<1 or n>26 then return false end;p[k]=n
 end
 d.policy={class=b.class,priorities=p};return c.buff_sensory_refresh()
end
function c.buff_sensory_vitals(v)
 local d=c.buff_sensory_source
 -- Missing herb in a partial Vitals payload cannot freshen old herb proof.
 if v.herb~=nil then d.vitals_at=buff_now()end
end
function c.buff_sensory_refresh()
 local s=c.current;local b=c.buffs.state(s);local d=c.buff_sensory_source
 if not c.buffs.set_sensory_context then return false end
 b.sensory_context=nil
 local defs=s.player.defences or {}
 local function active(v)return v==true or v==1 or v=="1"end
 d.blocked_reason=nil
 if active(b.have.mindseye)or active(defs.mindseye)or active(defs.allsight)then
  d.blocked_reason="BLOCKED: Mindseye one-time sensory protection active; controlled preparation required"
  return false
 end
 local epoch=b.sensory_epoch or 0
 if d.epoch~=epoch then
  if d.epoch~=nil then d.consumed_at=buff_now()end
  d.epoch=epoch
 end
 local p=d.policy
 local supply=c.supplies and c.supplies.state(c)or {};local stocks=supply.stocks or {}
 local values,evidence={},{};local oldest=d.vitals_at
 -- Tracked facts retain their ACTUAL observation time. Only fresh herb/vitals
 -- renew the short action context; a complete IC baseline stays event-tracked.
 local ledger=supply.ledger;local owner=c.supplies_owner
 local tracked=owner~=nil or ledger~=nil or c.ledger~=nil
 if tracked then
  if d.stock_owner~=owner then
   if d.stock_owner~=nil then
    d.owner_changed_at=buff_now();d.policy=nil
   end
   d.stock_owner=owner;d.stock_session=(d.stock_session or 0)+1;d.stock_witness={}
   if d.owner_changed_at then return false end
  end
  local ic=(supply.sources or {}).ic
  if not owner or owner.alive~=true or s.connected~=true or supply.tracked~=true or not ledger or not ic or ic.complete~=true or ic.stale~=false or ic.pending then return false end
  if type(ic.last_complete)~="number"or ic.last_complete~=ic.last_complete or ic.last_complete==-math.huge or ic.last_complete>buff_now()then return false end
  if d.owner_changed_at and ic.last_complete<=d.owner_changed_at then return false end
 end
 if not p or p.class~=b.class or not d.afflictions_known or not d.vitals_at then return false end
 if d.vitals_at>buff_now()or buff_now()-d.vitals_at>5 then return false end
 for _,pill in ipairs({"amaurosis","ototoxin"})do
  local key="ic:"..pill;local r=stocks[key]
  if r then
   if type(r.at)~="number"or r.at~=r.at or r.at>buff_now()then return false end
   if tracked then
    local fact=(ledger.cache or {})[key]
    local raw=c.supplies_data and c.supplies_data.stocks[key]
    local native=c.supply_ledger_data and c.supply_ledger_data.cache[key]
    local source=r.source
    local authoritative=source=="ic"or source=="gmcp.IRE.Rift.Change"or source=="native IC withdrawal"or source=="native IC deposit"
    if not authoritative or not fact or not raw or not native or fact.confidence~="observed"or fact.estimated~=false or fact.inferred==true or raw.inferred==true or raw.estimated==true or raw.confidence~=nil and raw.confidence~="observed" or native.inferred==true or r.inferred==true then return false end
    if fact.count~=r.count or raw.count~=r.count or fact.source~=source or raw.source~=source or fact.at~=r.at or fact.observed_at~=r.at or raw.at~=r.at then return false end
    if type(raw.version)~="number"or raw.version<1 or raw.version%1~=0 or raw.version==math.huge or fact.version~=nil and fact.version~=raw.version then return false end
    -- The ledger has no version field: pair its native record identity with
    -- the raw version once. A changed raw version without a new fact fails.
    local prior=d.stock_witness[key]
    if prior and prior.fact==native and prior.version~=raw.version then return false end
    d.stock_witness[key]={fact=native,version=raw.version}
    if type(r.count)~="number"or r.count<0 then return false end
    evidence[pill]={mode="tracked_ic_v1",tracked=true,count=r.count,source=source,observed_at=r.at,version=raw.version,owner_id=tostring(owner),session=d.stock_session}
   else
    -- Legacy standalone adapters have no ledger contract: never grant them
    -- indefinite stock freshness simply because they set a tracked flag.
    if buff_now()-r.at>5 or d.consumed_at and r.at<=d.consumed_at then return false end
    oldest=math.min(oldest,r.at)
   end
   values[pill]=r.count
  elseif tracked then return false end
 end
 if d.consumed_at and d.vitals_at<=d.consumed_at then return false end
 local r=c.runner or {};local m=s.mental or {};local w=s.walker or {};local g=c.elemental_recovery or {};local containers=c.containers_data or {}
 local phase=g.phase;if g.pending then phase=g.pending.phase end
 local globe_clear=not g.committed and (not c.elemental_recovery or phase=="idle"or phase=="waiting"or phase=="probe")
 local clear=not(r.waiting or r.fault or r.dispatching or r.transport_barrier or m.eq_pending or m.fault or w.pending or containers.barrier or containers.action_dispatching or g.dispatching)and globe_clear
 local hold=c.defense and c.defense.hold(s)
 local curing_clear=not hold and not(s.defense and s.defense.blocked and (s.defense.blocked.eat or s.defense.blocked.tree))
 for k,v in pairs(s.player.afflictions or {})do if (v==true or v==1 or v=="1")and k~="blindness"and k~="deafness"then curing_clear=false end end
 return c.buffs.set_sensory_context(s,{class=b.class,epoch=epoch,observed_at=oldest,herb=b.herb,priorities=p.priorities,stocks=values,stock_evidence=tracked and evidence or nil,eating_allowed=curing_clear,curing_clear=curing_clear,barriers_clear=clear})
end
-- Strict, solicited native 26-row transaction. A footer alone or omitted
-- sensory affliction is not priority 26. Wrapped bracket lists are staged.
function c.buff_sensory_text(text)
 local d=c.buff_sensory_source;local a=d.audit
 local line=tostring(text):gsub("\27%[[%d;]*m",""):match("^%s*(.-)%s*$")
 if line:lower():match("^you have .*priorit")or line:lower():match("cureset")then c.buff_sensory_revoke();return end
 if line=="Your affliction curing priorities:"then
  d.policy=nil;d.complete=nil;d.frame=nil
  c.buffs.state(c.current).sensory_context=nil
  if a and buff_now()>=a.at and buff_now()-a.at<=12 then d.frame={rows={},n=0,request=a.serial,class=a.class,lines=0}end
  return
 end
 local f=d.frame;if not f then return end
 f.lines=f.lines+1
 if not a or a.serial~=f.request or buff_now()-a.at>12 or f.lines>250 then c.buff_sensory_revoke();return end
 if line=="Affs with priority 26 are ignored."then
  d.frame=nil
  if f.n~=26 then c.buff_sensory_revoke();return end
  local names={};local priorities={}
  for i=1,26 do
   local body=f.rows[i]:match("^%s*(.-)%s*$")
   while body~=""do
    local category,list,tail=body:match("^([%a_]+)%s*:%s*%[([^%[%]]*)%]%s*(.*)$")
    if not category then c.buff_sensory_revoke();return end
    if list:match("^%s*,")or list:match(",%s*$")or list:match(",%s*,")then c.buff_sensory_revoke();return end
    for token in (list..","):gmatch("(.-),")do
     token=token:match("^%s*(.-)%s*$")
     if token~=""then
      local identifier=token:match("^[%a][%w_]*$")
      if not identifier then
       local part,amount=token:match("^pre%-restore ([a-z ]+) %((%d+%.?%d*)%%%)$")
       local parts={head=true,torso=true,arms=true,legs=true,["left arm"]=true,["right arm"]=true,["left leg"]=true,["right leg"]=true}
       if not part or not parts[part]or not tonumber(amount)or tonumber(amount)>100 then c.buff_sensory_revoke();return end
      end
      if names[token]then c.buff_sensory_revoke();return end
      names[token]=true;if token=="blindness"or token=="deafness"then priorities[token]=i end
     end
    end
    body=tail
   end
  end
  d.complete={valid_evidence=true,source="native_affliction_priority_list",request=f.request,class=f.class,priorities=priorities}
  return
 end
 local row,body=line:match("^(%d+)%)%s*(.*)$")
 if row then
  row=tonumber(row)
  if row~=f.n+1 or row>26 then c.buff_sensory_revoke();return end
  f.n=row;f.rows[row]=body
 elseif line~=""and f.n>0 then f.rows[f.n]=f.rows[f.n].." "..line
 elseif line~=""then c.buff_sensory_revoke()end
end
function c.buff_sensory_prompt()
 local d=c.buff_sensory_source;local evidence=d.complete
 if evidence then d.complete=nil;return c.buff_sensory_policy(evidence)end
 if d.frame then c.buff_sensory_revoke()end
 return false
end
local function buff_invalidate()
 c.buff_sensory_revoke();c.buff_sensory_source.vitals_at=nil;c.buff_sensory_source.afflictions_known=nil
  c.buffs.invalidate(c.current);local b=c.buffs.state(c.current);c.buff_skill_seen=nil
  b.native_priorities={};b.native_full_required=true;b.native_version=(b.native_version or 0)+1;b.native_listing=nil;b.native_status=nil;b.native_defences=nil
 if b.query and b.query.kind=="skills"then b.query=nil end
 if b.pending then b.pending.confirmed=false;b.pending.prompt=nil;b.pending.prompt_ready=false end
 -- Fence cached payloads across class/session boundaries, including in-place GMCP tables.
 local skills=gmcp and gmcp.Char and gmcp.Char.Skills or {}
 c.buff_groups_seen=skills.Groups;c.buff_list_seen=skills.List
end
buff_invalidate() -- cached pre-reload skill payloads are not fresh ownership
local function buff_snapshot(source)
 local g=gmcp or {};local v=g.Char and g.Char.Vitals or {};local status=g.Char and g.Char.Status or {}
 local observed=c.current.class_observations
 local name=tostring(observed and observed.class and observed.class.value or c.current.player.class or status.class or "")
 if name~=c.buff_class_seen then
  if c.buff_class_seen~=nil then buff_invalidate();if c.walker_boot then c.walker_boot.revoke(c,"class scope changed")end end
  c.buff_class_seen=name;c.buffs.set_class(c.current,name);c.current.player.class=name
 end
 for key,field in pairs({wp="willpower",maxwp="maxwillpower"})do if tonumber(v[key])then c.current.player[field]=tonumber(v[key])end end
 local skills=g.Char and g.Char.Skills or {}
 local groups,list=skills.Groups,skills.List
 -- Events also recognize payloads updated in place. Polling consumes new identities
 -- once only; a cached group cannot re-infer all after a restrictive List.
 local fresh_groups=source=="gmcp.Char.Skills.Groups" or groups~=c.buff_groups_seen
 local fresh_list=source=="gmcp.Char.Skills.List" or list~=c.buff_list_seen
 c.buff_groups_seen=groups;c.buff_list_seen=list
 c.buff_sensory_refresh()
 if not c.buffs.supported_class(c.current.player.class)then return end
 if fresh_groups then c.buffs.set_groups(c.current,groups) end
 if fresh_list and type(list)=="table" and type(list.group)=="string" and type(list.list)=="table" then
  c.buffs.set_group_known(c.current,list.group,list.list)
 end
end
-- Explicit event source is also the narrow hook for a handler-only loader.
c.buff_snapshot=buff_snapshot
local function buff_preferences(save)
 local path=root.."defup-settings.json";local d=c.buffs.state(c.current)
 if not yajl or not yajl.to_value or not yajl.to_string then return false,"JSON support unavailable; preferences not saved" end
 if not save then
  local file=io.open(path,"r");if not file then return true end
  local content=file:read("*a");file:close();local ok,data=pcall(yajl.to_value,content)
  if not ok or type(data)~="table"or data.version~=1 or type(data.wanted)~="table"then return false,"Invalid defense settings; safe defaults used" end
  for _,entry in ipairs(c.buffs.catalog)do if type(data.wanted[entry.key])=="boolean"then d.wanted[entry.key]=data.wanted[entry.key]end end
  return true
 end
 local wanted={};for _,entry in ipairs(c.buffs.catalog)do wanted[entry.key]=d.wanted[entry.key]==true end
 local encoded=yajl.to_string({version=1,wanted=wanted});local file,err=io.open(path..".new","w");if not file then return false,err end
 local wrote,why=file:write(encoded);file:close();if not wrote then return false,why end
 local ok,reason=os.rename(path..".new",path);if not ok then return false,reason end
 local check=io.open(path,"r");if not check then return false,"settings readback failed"end;local actual=check:read("*a");check:close()
 if actual~=encoded then return false,"settings readback mismatch"end
 return true
end
buff_snapshot();local prefs_ok,prefs_error=buff_preferences(false);if not prefs_ok then print(prefs_error)end
local function buff_timer()
 c.buff_timer=nil
 if c.buffs.has_work(c.current)then
  if not c.watch_timer then combat_v2_tick()end
  c.buff_timer=tempTimer(1,buff_timer)
 end
end
local function buff_dispatch(command)
 local audit=command=="racial help irongrip"or command=="racial skills"or command=="defences"or command=="tattoos"or command=="firstaid"or command=="firstaid priority defence list"or command=="firstaid priority list"or command=="ic"
 for _,group in ipairs(c.buffs.audit_groups(c.current.player.class)or{})do if command=="ab "..group then audit=true end end
 local allowed=audit;local curative=false;local prepare=false
 for _,e in ipairs(c.buffs.catalog)do
  if command==e.command or command==e.off or e.curative and command==e.prepare then allowed=true end
  if e.curative and (command==e.command or command==e.prepare)then curative=true;prepare=command==e.prepare end
 end
 assert(allowed,"Defense command rejected")
 if prepare and not c.buff_sensory_refresh()then return false end
 c.state.record(c.current,audit and"buff_audit"or"buff_send",command)
 local result=(c.buff_sender or send)(command)
 -- Revalidate synchronous changes after OUTC before the backend considers EAT.
 -- After EAT, note the new epoch immediately without replaying old resources.
 if curative then c.buff_sensory_refresh()end
 return result
end
function c.buff_sensory_audit(stock)
 local s=c.current;local d=c.buff_sensory_source
 if not s.connected or s.player.dead then return false,"Disconnected"end
 if getConnectionInfo then local _,_,tcp=getConnectionInfo();if not tcp then return false,"Disconnected"end end
 d.serial=d.serial+1;d.policy=nil;d.frame=nil;d.complete=nil;d.audit={serial=d.serial,class=c.buffs.state(s).class,at=buff_now()}
 c.buffs.state(s).sensory_context=nil
 local token=d.serial
 local ok,result=pcall(buff_dispatch,"firstaid priority list")
 if not ok or result==false then c.buff_sensory_revoke();return false,"Sensory policy audit failed"end
 if stock then local sent,result=pcall(buff_dispatch,"ic");if not sent or result==false then return false,"Sensory stock request failed"end end
 return true,token
end
local function buff_wake()
 if c.buffs.has_work(c.current) and not c.buff_timer then c.buff_timer=tempTimer(1,buff_timer)end
end
function combat_v2_supplies(action)
 action=tostring(action or"status"):lower()
 if not c.supplies then return false,"Supply monitor unavailable"end
 if action=="check"or action=="audit"then
  return c.supplies.audit(c)
 elseif action=="usage"then for _,line in ipairs(c.supplies.report(c))do print(line)end;return true
 elseif action~="status"then return false,"cv2 supplies status | usage | check"end
 local s=c.supplies.state(c);print("FLUIDCACHE",s.level,s.status,"health",s.stocks.health and s.stocks.health.count or"unknown","mana",s.stocks.mana and s.stocks.mana.count or"unknown");return true
end
function combat_v2_globe(action)
 action=tostring(action or"status"):lower()
 if not c.elementals then return false,"Globe recovery module unavailable"end
 local b=c.elementals.state(c)
 if action=="on"or action=="off"then
  if action=="on"and not b.attached then c.elementals.attach(c)end
  local ok=c.elementals.arm(c,action=="on");refresh();return ok,b.status
 elseif action~="status"then return false,"cv2 globe on|off|status"end
 print("GLOBE: "..(c.mode=="BASH"and b.armed and"ON"or"OFF").." - "..tostring(b.status));return true,b.status
end
function combat_v2_buffs(action,rest)
 action=(action or "status"):lower();rest=(rest or ""):lower():match("^%s*(.-)%s*$")
 if action=="defup"then local sub,args=rest:match("^(%S+)%s*(.*)$");action=sub or "start";rest=args or ""end
 local ok,why=true,nil
 buff_snapshot()
 if action=="show"then return c.gui.show_defenses()end
 if action=="save"then local ok,why=buff_preferences(true);if ok then print("Defense choices saved; upkeep arm state is never saved")end;return ok,why end
 if action=="sensory"then return c.buff_sensory_audit(rest=="stock")end
 if action=="audit"then
  if not c.current.connected or c.current.player.dead then return false,"Disconnected: defense audit unavailable"end
  if getConnectionInfo then local _,_,tcp=getConnectionInfo();if not tcp then return false,"Disconnected"end end
  local commands={}
  for _,group in ipairs(c.buffs.audit_groups(c.current.player.class)or{})do commands[#commands+1]="ab "..group end
  for _,command in ipairs({"tattoos","defences","firstaid","firstaid priority defence list"})do commands[#commands+1]=command end
  for _,command in ipairs(commands)do
   local sent,result=pcall(buff_dispatch,command)
   if not sent or result==false then return false,"Audit request failed: "..tostring(result)end
  end
  return true,"Read-only defense/ability/tattoo/native FIRSTAID audit requested"
 elseif action=="native"then
   local key,value=rest:match("^([%a_]+)%s+(%a+)$")
   if not key or not c.buffs.native_catalog or not c.buffs.native_catalog[key] or (value~="on"and value~="off")then return false,"Native defense requires a supported name and on|off"end
   if not c.current.connected or c.current.player.dead or (tonumber(c.current.player.hp)or 0)<=0 then return false,"Disconnected/dead: native defense configuration unavailable"end
   if getConnectionInfo then local _,_,tcp=getConnectionInfo();if not tcp then return false,"Disconnected"end end
   if c.buffs.native_priority(c.current,key)==nil then return false,"Native priorities unknown; use defup audit first"end
   local priority=value=="off"and 26 or c.buffs.native_enable_priority(c.current,key)
   if type(priority)~="number"or priority%1~=0 or priority<1 or priority>26 or (value=="on"and priority==26)then return false,"Invalid native priority"end
   local command="firstaid priority defence "..key.." "..priority
   if not c.buffs.native_request(c.current,key,priority)then return false,"Native priorities unknown; use defup audit first"end
   local sent,result=pcall(c.buff_sender or send,command)
   if not sent or result==false then return false,"Native defense setting failed; readback required"end
   c.state.record(c.current,"buff_native",command)
   local queried,qresult=pcall(c.buff_sender or send,"firstaid priority defence list")
   if not queried or qresult==false then return false,"Setting requested but readback failed; use defup audit"end
   return true,"Native priority requested; server readback required. Global FIRSTAID switches unchanged."
 elseif action=="status"then
  local d=c.buffs.state(c.current);print("DEFUP: "..tostring(c.buff_status or d.status or "idle").."; upkeep="..tostring(d.master))
  for _,entry in ipairs(c.buffs.catalog)do print(entry.key.." wanted="..tostring(d.wanted[entry.key]).." active="..tostring(d.have and d.have[entry.key]or false)..(entry.drain and " [DRAIN / OPT-IN]"or""))end;return true
 elseif action=="stop"then c.buffs.stop(c.current,"defup/upkeep stopped; committed action still acknowledged")
 elseif action=="reset"then combat_v2_stop("reviewed defup reset");c.buffs.reset(c.current);c.buff_status="Reviewed reset; combat/upkeep OFF"
 elseif action=="start"then
  ok,why=c.buffs.start(c.current)
 elseif action=="keep"then
  if rest=="on"or rest=="off"then
   ok,why=c.buffs.master(c.current,rest=="on")
   if rest=="off"then print("Upkeep paused; active drains remain. Use defkeep NAME off to cancel a specific supported defense.")end
  else
   local key,value=rest:match("^([%a_]+)%s+(%a+)$")
   if not key or (value~="on"and value~="off")then return false,"defkeep on|off|NAME on|off"end
   if c.buffs.native_catalog and c.buffs.native_catalog[key]then return combat_v2_buffs("native",rest)end
   if key=="blindness"or key=="deafness"then
    -- A saved wanted flag never grants current-session sensory opt-in.
    ok,why=c.buffs.select_sensory(c.current,key,value=="on")
    if not ok and c.buff_sensory_source.blocked_reason then why=c.buff_sensory_source.blocked_reason end
    if not ok and why~="CURABLE AFFLICTION: self-affliction retired" and value=="on"and not c.buff_sensory_source.blocked_reason then
     local d=c.buff_sensory_source;local need=key..":"..tostring(c.buffs.state(c.current).sensory_epoch or 0)
     if not d.requests[need]then
      d.requests[need]=true
      local stocks=c.supplies and c.supplies.state(c).stocks or {};local pill=key=="blindness"and"amaurosis"or"ototoxin";local r=stocks["ic:"..pill]
      local missing=not r or type(r.at)~="number"or buff_now()-r.at>5
      c.buff_sensory_audit(missing)
     end
    end
   else ok,why=c.buffs.toggle(c.current,key,value=="on")end
   if ok then local saved,err=buff_preferences(true);if not saved then print("Defense choice applied but NOT saved: "..tostring(err))end end
  end
 else return false,"defup [status|stop|audit|sensory [stock]|reset]; defkeep on|off|NAME on|off; cv2 defs"end
 if not ok then return false,why end
 buff_wake();combat_v2_tick();if why then print(why)end;return true,why
end

function combat_v2_priority_held()
 local r=c.runner or {};local root=r.root or c.root or {};local s=c.current
 -- Retargeting is not settlement authority. Check distinct roots as well as
 -- controller/runner transport slots without clearing any owner's state.
 for _,owner in ipairs({c,r,r.root or {},c.root or {}})do
  for _,field in ipairs({'transport_unknown','transportUnknown','transport_commit','transportCommit','transport_barrier','transportBarrier','transport_barriers','transportBarriers','dispatching','action_dispatching','actionDispatching'})do
   local v=owner[field]
   if type(v)=='table'and next(v)~=nil or type(v)~='table'and v~=nil and v~=false then return true end
  end
 end
 local class_held=c.class_router.barrier(s);if class_held then return true end
 local m=s.mental or {};local b=s.buffs or {};local g=c.elemental_recovery or {};local co=c.containers_data or {}
 return r.waiting or r.dispatching or r.transport_commit or r.transport_barrier or r.transport_unknown or c.transport_unknown or root.transport_unknown or root.dispatching or root.action_dispatching or m.pending or m.eq_pending or m.dispatching or b.pending or b.dispatching or g.committed or g.dispatching or co.barrier or co.action_dispatching or c.monk.flurry_active and c.monk.flurry_active(s)
end
local function cancel_ih()
 if c.ih_timer then killTimer(c.ih_timer);c.ih_timer=nil end
 local scan=c.current.hunting.ih;if scan then scan.active=false;scan.pending=false end
end
local function enter_room_watch()
 local s=c.current;local scan=s.hunting.ih;cancel_ih()
 s.hunting.watch={room_id=s.room.id,checked_version=s.hunting.area_auto and (s.room.item_version or 0)or scan and scan.start_version or (s.room.item_version or 0)};s.hunting.verified_generation=nil
 local why=scan and scan.last_failure or (scan and scan.entry_full and "native FULL inspected; no matching target"or "3 IH checks exhausted")
 c.runner.status="BASH armed: "..why.."; watching GMCP room updates"
 s.hunting.watch.reason=why;c.state.record(s,"ih_watch",why.."; quiet GMCP watch");refresh();return false,c.runner.status
end
-- Failed IH checks retry at most three times, then wait for real room updates.
function combat_v2_ih_result()
 local s=c.current;local scan=s.hunting.ih
 if c.mode~="BASH" or not scan or not scan.active or not scan.pending or not scan.responded then return false end
 if scan.invalidated or (scan.recovery_prompt or s.hunting.area_auto or s.hunting.manual_target)and not scan.prompt_ready then return false,"awaiting fresh solicited list and prompt"end
 if scan.entry_full and not c.policy.allowed(s)and not(c.walker_boot and c.walker_boot.occupied(c))then return false,'entry waits for current player/area proof'end
 if (s.hunting.preset or s.hunting.manual_target)and combat_v2_priority_held()then return false,"priority waits for action settlement"end
 if c.walker_boot then c.walker_boot.inspected(c,scan)end
 if c.walker_boot and c.walker_boot.occupied(c)then
  if c.walker_boot.skip(c)then cancel_ih();return combat_v2_tick()end
  return false,'occupied room needs fresh departure evidence'
 end
 if s.hunting.area_auto and c.areas.fresh(s)and scan.items==s.room.items then
  s.hunting.auto_certificate={room=s.room.id,area=s.room.area,items=s.room.items,version=s.room.item_version}
 end
 if scan.prompt_ready and c.areas.fresh(s)and scan.items==s.room.items then
  s.hunting.manual_certificate={room=s.room.id,area=s.room.area,items=s.room.items,version=s.room.item_version,at=getEpoch and getEpoch()or os.clock()}
 end
 local ok,why=c.bashing.ih_select(s)
 if ok then
  cancel_ih();s.hunting.verified_generation=s.target_generation
  c.runner.status="IH confirmed target "..tostring(s.target.name);c.state.record(s,"ih_found",s.target.name)
  return combat_v2_tick()
 end
 if c.walker_boot and c.walker_boot.clear(c,scan)then enter_room_watch();return combat_v2_tick()end
 -- Native entry was already a complete inspection, not attempt zero of an
 -- unsent retry chain. Settle unknown/no-target FULLs into the ordinary watch.
 if s.hunting.area_auto or scan.entry_full or scan.attempts>=3 then scan.last_failure=why;return enter_room_watch() end
 scan.last_failure=why;c.state.record(s,"ih_miss",scan.attempts.."/3: "..why)
 c.runner.status="BASH armed: no matching target; IH check "..scan.attempts..", retry in 2s";refresh();return false
end
function combat_v2_request_ih()
 if c.walker_boot and c.walker_boot.held(c)then return false,"movement unresolved"end
 local s=c.current;local scan=s.hunting.ih
 if c.mode~="BASH" or not scan or not scan.active then return false end
 if not s.connected or (tonumber(s.player.hp) or 0)<=0 or s.player.dead then cancel_ih();c.runner.status="BASH paused: disconnected / dead";refresh();return false end
 if c.walker_boot and c.walker_boot.entry_wait(c)then return false,'awaiting native entry FULL/prompt'end
 local safe,reason=c.policy.allowed(s);if not safe and not(c.walker_boot and c.walker_boot.occupied(c))then cancel_ih();c.runner.status=reason;refresh();return false end
 if scan.attempts>=3 then return enter_room_watch() end
 if not c.bashing.ih_request(s) then return false end
 c.runner.status="Checking IH "..scan.attempts;c.state.record(s,"ih_request",scan.attempts.."/3")
 c.ih_timer=tempTimer(2,function()
  if c.mode~="BASH" or c.current.hunting.ih~=scan or not scan.active then return end
  c.ih_timer=nil
  if scan.pending then scan.pending=false;scan.last_failure="IH response unavailable";c.state.record(s,"ih_timeout",scan.attempts.."/3") end
  combat_v2_request_ih()
 end)
 local ok,why=pcall(function()
  -- IH does not refresh an unchanged item list by itself. Aetolia flushes
  -- this explicit GMCP request when the following IH produces its prompt.
  sendGMCP([[Char.Items.Room ""]])
  local sender=c.ih_sender or send;sender("ih")
 end)
 if not ok then cancel_ih();c.runner.fault="IH send failed: "..tostring(why);c.runner.status=c.runner.fault;refresh();return false end
 refresh();return true
end
-- force=true retains the explicit request contract for external callers.
-- Internal automatic refreshes pass defer_entry=true: entry deferral is false,
-- never a promise of an IH that has neither query nor timer ownership.
function combat_v2_start_ih(reason,force,defer_entry)
 if c.walker_boot and c.walker_boot.held(c)then return false,"movement unresolved"end
 if c.mode~="BASH" then return false end
 local explicit=force==true and not defer_entry
 if c.walker_boot and c.walker_boot.entry_wait(c,explicit)then return false,'awaiting native entry FULL/prompt'end
 local entry=c.current.hunting.entry
 if explicit and entry and not entry.done then
  -- An explicit solicited inspection supersedes (rather than impersonates)
  -- the unsolicited native-entry window; keep the established IH contract.
  entry.done=true;entry.explicit=true
  if entry.scan==c.current.hunting.ih then cancel_ih()end
 end
 if entry and entry.fallback and not entry.done and reason~='manual IH verification'and entry.fallback_scan
  and entry.fallback_scan.attempts>=3 then return false,'entry fallback budget exhausted; held for genuine evidence'end
 if force then c.current.hunting.watch=nil end
 if c.current.hunting.watch then return false,"watching GMCP room updates" end
 local scan=c.current.hunting.ih
 if scan and scan.active then return false,"IH already pending" end
 cancel_ih();c.bashing.ih_begin(c.current);c.runner.pending=nil
 if entry and entry.fallback and not entry.done then entry.fallback_scan=c.current.hunting.ih;entry.fallback_scan.recovery_prompt=true end
 if c.retry_timer then killTimer(c.retry_timer);c.retry_timer=nil end
 c.state.record(c.current,"ih_begin",reason or "target verification")
 return combat_v2_request_ih()
end
function combat_v2_stop(reason)
 if c.minigames then c.minigames.stop(reason or "Combat V2 STOP")end
 if c.elementals then c.elementals.arm(c,false)end
 c.buffs.stop(c.current,reason or "OFF; upkeep disarmed")
 if c.monk.cancel_flurry then c.monk.cancel_flurry(c.current,"OFF")end
 cancel_ih();c.current.hunting.watch=nil;c.current.hunting.manual_target=nil;c.current.hunting.manual_certificate=nil;c.current.hunting.area_auto_intent=nil;c.current.hunting.area_auto=nil;c.current.hunting.auto_certificate=nil
 if c.current.training_battle_ended then
  local m=c.current.mental
  if m then if m.target then pcall(send,"mind cease") end;m.status="stopped";m.target=nil;m.lock_target=nil;m.eq_pending=nil end
 end
 c.runner_module.stop(c.runner,reason);c.mode="OFF";c.current.stop_reason=nil
 c.current.stats.stops=c.current.stats.stops+1;c.state.record(c.current,"stop",reason or "OFF")
 for _,key in ipairs({"retry_timer","watch_timer","ih_timer"}) do if c[key] then killTimer(c[key]);c[key]=nil end end
 refresh();return true
end
local function watchdog()
 c.watch_timer=nil
 if c.mode=="BASH" or c.mode=="FULL_AUTO" then combat_v2_tick()
 elseif c.runner_module.watchdog(c.runner) then combat_v2_stop(c.runner.status);return end
 if c.mode~="OFF" and c.mode~="SHADOW" then c.watch_timer=tempTimer(1,watchdog) end
end
-- Pure configuration gate: stricter than read-only inventory/travel readiness.
-- Inspect both roots; a distinct runner root must not hide shared ownership.
function combat_v2_area_settled()
 local s=c.current;local r=c.runner or {};local w=s.walker or {}
 if c.mode~='OFF'or s.mode~='OFF'or r.mode~='OFF'then return false end
 local function occupied(v)return type(v)=='table'and next(v)~=nil or type(v)~='table'and v~=nil and v~=false end
 local function any(t,keys)
  if type(t)~='table'then return false end
  for _,k in ipairs(keys)do if occupied(t[k])then return true end end
  return false
 end
 local barriers={'transport_unknown','transportUnknown','transport_commit','transportCommit','transport_barrier','transportBarrier','transport_barriers','transportBarriers','dispatching','action_dispatching','actionDispatching','committed','pending','fault'}
 if combat_v2_priority_held()or any(c,barriers)or any(r,barriers)or any(r.root,barriers)or any(c.root,barriers)then return false end
 if any(w,{'active','offer','pending','dispatching','physical_dispatch','arrival_hold','restock_checkpoint','suspended','suspension','fault'})then return false end
 local globe=c.elemental_recovery or {};local containers=c.containers_data or {}
 local terminal=false
 local classifier=c.travel_module and c.travel_module.terminal_globe_exhaustion
 if globe.fault=='all carried globes exhausted'and not globe.pending and type(classifier)=='function'then
  local ok,result=pcall(classifier,c);terminal=ok and result==true
 end
 for _,owner in ipairs({s.mental or {},s.buffs or {},globe,containers,c.tattoo_owner or {}})do
  for _,field in ipairs({'pending','eq_pending','dispatching','action_dispatching','committed','barrier','fault','txn','query','quarantine','transport_unknown','transportUnknown','transport_commit','transportCommit','transport_barrier','transportBarrier','transport_barriers','transportBarriers'})do
   if occupied(owner[field])then
    -- Neither exception grants inventory confidence or resource/action authority.
    -- Preserve the retired diagnostic and unrelated read-only container stream.
    local retired=owner==globe and field=='fault'and terminal
    local passive_stream=owner==containers and field=='quarantine'and owner.quarantine=='response timeout'
    if not retired and not passive_stream then return false end
   end
  end
 end
 if any((c.elemental_recovery or {}).pool,{'query','dispatching','pending','fault'})then return false end
 local tr=c.travel_owner or c.travel_state or (c.travel and c.travel.state)or {}
 if any(tr,{'pending','intent','route','pumping','stopping','dispatching','fault','follow_pending','follow_fault','follow_due','recall_due','recalled','refresh_due','refresh_dispatching','haven_refresh'})then return false end
 if tr.phase and tr.phase~='idle'then return false end
 local d=c.restock_data or {}
 if any(d,{'busy','reserved','owned_pause','owned_lease','lease','checkpoint','pending','purchase','query_quarantine','dispatching','route_owner','fault'})then return false end
 if d.active and d.phase~='monitor'and d.phase~='idle'and d.phase~='off'then return false end
 if c.user_activity~=nil and c.user_activity~=false and c.user_activity~=d then return false end
 local restock=c.restock_module or c.restock_boot
 if restock and ((restock.busy and restock.busy(c))or (restock.movement_reserved and restock.movement_reserved(c))or (restock.reserved and restock.reserved(c))or (restock.owns_transition and restock.owns_transition(c)))then return false end
 if c.convenience and ((c.convenience.busy and c.convenience.busy(c))or (c.convenience.hold and c.convenience.hold(c)))then return false end
 if c.lunch_boot and c.lunch_boot.busy and c.lunch_boot.busy(c)then return false end
 return true
end
function combat_v2_area_configure(id,area,rooms,encounter)
 if not combat_v2_area_settled()then return false,'configure only while OFF and fully settled'end
 local ok,why=c.areas.configure(c.current,id,area,rooms,encounter)
 if ok and c.walker_boot then c.walker_boot.revoke(c,'private preset configured; fresh consent required')end
 return ok,why
end
function combat_v2_area_preset(args)
 local action,id=tostring(args or ''):match('^(%S+)%s*(.-)$');action=(action or 'status'):lower()
 if action=='list'then
  local ids={};for k in pairs(c.areas.catalog)do ids[#ids+1]=k end;table.sort(ids);print('Area presets: '..table.concat(ids,', '));return true
 elseif action=='status'then
  local p=c.current.hunting.preset;local status=p and (p.id..' / '..p.area)or 'none (stationary legacy queue)'
  print('Area preset: '..status..'; '..tostring(c.runner.status));return true,status
 elseif action~='select'and action~='off'and action~='pressure'then return false,'cv2 area list|status|select PRESET|pressure 1..4|off; area yes|no is separate policy consent'end
 if not combat_v2_area_settled()then return false,'configure only while OFF and fully settled'end
 local ok,why=true,'Preset OFF'
 if action=='select'then ok,why=c.areas.select(c.current,id)
 elseif action=='pressure'then
  local p=c.current.hunting.preset;local limit=tonumber(id)
  if not p or p.id~='tiyen'or not limit or limit%1~=0 or limit<1 or limit>4 then return false,'select Tiyen; pressure limit must be an integer 1..4'end
  p.cutter_limit=limit;c.current.hunting.area_dirty=true;why='Cutter pressure HOLD at '..limit..'; no retreat'
 end
 if not ok then return false,why end
 if c.walker_boot then c.walker_boot.revoke(c,'area preset changed; fresh walking consent required')end
 cancel_ih();c.current.hunting.watch=nil;c.current.hunting.verified_generation=nil;c.runner.pending=nil
 if action=='off'then c.current.hunting.preset=nil;c.areas.invalidate(c.current)end
 print(why);return true,why
end
function combat_v2_area_approve(visit,yes)
 local ok,why=c.policy.approve(c.current,visit,yes~=false)
 if ok then combat_v2_tick() end
 return ok,why
end
local function area_prompt()
 local p=c.current.policy
 if p.areas_loaded and not c.policy.area_allowed(c.current) and p.prompted~=p.visit then
  p.prompted=p.visit
  print("BASH PAUSED: "..tostring(c.current.room.area).." is not in AREAS. Enable bashing for this area visit?")
  if echoLink then
   echoLink("[Enable here] ","combat_v2_area_approve("..p.visit..",true)","Approve only this area visit",true)
   echoLink("[Keep paused]\n","combat_v2_area_approve("..p.visit..",false)","Do not attack here",true)
  else print("cv2 area yes / cv2 area no") end
 end
end
function combat_v2_tick()
 local s=c.current;buff_snapshot()
 if s.stop_reason then
  if s.stop_reason=="training battle ended" then combat_v2_stop(s.stop_reason);return false,"training battle ended" end
  if s.stop_reason=="target slain" and c.mode=="BASH" and s.hunting.active then
   s.stop_reason=nil;c.areas.killed(s);local ok=c.bashing.killed(s)
   if not ok then s.hunting.active=true;s.stop_reason=nil end
   combat_v2_start_ih("target slain; refresh room");return false,"checking IH"
  elseif c.mode=="BASH" and (s.stop_reason=="target unavailable" or s.stop_reason=="target left room; confirmation required") then
   local why=s.stop_reason;s.stop_reason=nil
   if why=="target unavailable" then c.runner.waiting=false end
   combat_v2_start_ih(why);return false,"checking IH"
  elseif c.mode=="BASH" then local why=s.stop_reason;s.stop_reason=nil;cancel_ih();c.runner.status="BASH paused: "..why;refresh();return false,why
  else local why=s.stop_reason;combat_v2_stop(why);return false,why end
 end
 local defense=c.defense.service(s,c.defense_sender or send)
 c.runner_module.update_balance(c.runner)
 c.buff_sensory_refresh() -- recovery may have just released the prior attack wait
 local flurry_hold=c.mode=="BASH"and c.monk.flurry_active and c.monk.flurry_active(s)
 local buffs=c.buffs.service(s,c.runner,buff_dispatch,defense.hold or flurry_hold);c.buff_status=buffs.status
 if buffs.busy then c.runner.status="DEFUP: "..tostring(buffs.status);refresh();return false,c.runner.status end
 if defense.hold and (c.mode=="FULL_AUTO" or c.mode=="BASH") then c.runner_module.update_balance(c.runner);c.runner.pending=nil;c.runner.status="DEFENSE: "..defense.phase;refresh();return false,c.runner.status end
 if c.mode=="BASH" then
  c.runner_module.update_balance(c.runner);c.runner_module.watchdog(c.runner)
  if c.runner.fault then cancel_ih();c.runner.status=c.runner.fault;refresh();return false,c.runner.fault end
  local automatic,auto_reason=c.areas.auto_scope(s)
  if automatic then
   if auto_reason and not c.areas.manual_permitted(s)then
       cancel_ih();s.hunting.verified_generation=nil;c.runner.pending=nil
    c.runner.status='BASH armed HOLD: '..auto_reason;refresh();return false,c.runner.status
   end
   -- New visit enrollment is an explicit consequence of this session's BASH
   -- discovery intent, not replayed consent from a previous visit. Denial wins.
   if not c.policy.area_allowed(s)and s.policy.denied~=s.policy.visit then c.policy.approve(s,s.policy.visit,true)end
  end
  for _,command in ipairs(c.policy.services(s)) do send(command) end
  local safe,why=c.policy.allowed(s)
  if not safe or not s.connected or s.player.dead or (tonumber(s.player.hp) or 0)<=0 then
   cancel_ih();s.hunting.verified_generation=nil;c.runner.pending=nil
   c.runner.status=not s.connected and "BASH paused: disconnected" or s.player.dead and "BASH paused: dead" or why
   area_prompt();refresh();return false,c.runner.status
  end
  -- Module support is distinct from per-action readiness. Target acquisition,
  -- curing and genuine FULL refresh must run before an adapter can propose.
  -- Runner validation remains the sole attack-authorization boundary.
  if not c.class_router.supported(s.player.class)then
   s.hunting.verified_generation=nil;c.runner.pending=nil
   c.runner.status='BASH paused: current class has no approved offense adapter';refresh();return false,c.runner.status
  end
  if s.player.class~='Monk'then
   local held,why=c.class_router.barrier(s)
   if held then c.runner.status='BASH: '..tostring(why);refresh();return false,why end
  end
  if s.hunting.area_auto then
   local scan=s.hunting.ih;local watch=s.hunting.watch
   if watch and watch.room_id==s.room.id and watch.checked_version==s.room.item_version then
    c.runner.status='BASH armed: '..tostring(watch.reason or 'no eligible area NPC; waiting for native room changes');refresh();return false,c.runner.status
   end
   if not c.areas.auto_certified(s)or s.hunting.manual_target and not c.areas.manual_certified(s)then
    s.hunting.verified_generation=nil
    if combat_v2_priority_held()then return false,'priority waits for action settlement'end
    if scan and scan.active then
     if scan.pending and scan.responded then return combat_v2_ih_result()end
     return false,'checking IH'
    end
    combat_v2_start_ih('stationary native area refresh',true,true);return false,'checking IH'
   end
  end
  c.areas.prune_defensive(s)
  local obsolete=s.hunting.defensive_selected
  if obsolete and not c.areas.defensive_eligible(s,obsolete)then
   -- A tombstone must revoke the old generation before legacy IH can resume.
   -- Retargeting is never an acknowledgement of an in-flight action.
   if tostring(s.target.name)==obsolete then
    s.hunting.verified_generation=nil
    if combat_v2_priority_held()then return false,"priority waits for action settlement"end
    c.state.set_target(s,"");s.hunting.query=nil;s.hunting.target_name=nil
   end
   s.hunting.defensive_selected=nil;s.hunting.area_dirty=true
  end
  if (s.hunting.area_auto or s.hunting.preset or s.hunting.defensive or s.hunting.defensive_selected or s.hunting.manual_target)and s.hunting.area_dirty then
   local r=c.runner
   if combat_v2_priority_held()then return false,"priority waits for action settlement"end
   local scan=s.hunting.ih
   if scan and scan.active and scan.pending and scan.responded then return combat_v2_ih_result()end
   if c.areas.fresh(s)and not s.hunting.area_recovery and (not(scan and scan.active)or s.hunting.defensive and not(scan and scan.pending))then
    local id,reason=c.areas.pick(s,s.room.items)
    if id then
     c.areas.certify_defensive(s,id)
     if tostring(s.target.name)~=id or s.target.dead then c.state.set_target(s,id);r.pending=nil end
     s.target.display_name=s.room.items[id].name;s.hunting.target_name=s.target.display_name
     s.hunting.verified_generation=s.target_generation;s.hunting.area_dirty=false;cancel_ih()
    else s.hunting.verified_generation=nil;r.pending=nil;c.runner.status=reason;refresh();return false,reason end
   else
    s.hunting.verified_generation=nil
    combat_v2_start_ih("priority requires fresh room list",true,true);return false,"checking IH"
   end
  end
  if s.hunting.ih and s.hunting.ih.active then refresh();return false,"checking IH" end
  local watch=s.hunting.watch
  if watch then
   if watch.room_id~=s.room.id then s.hunting.watch=nil
   else
    local version=s.room.item_version or 0
    if version>(watch.checked_version or 0) then
     watch.checked_version=version
     if c.bashing.watch_select(s) then s.hunting.verified_generation=s.target_generation;c.state.record(s,"gmcp_found",s.target.name) end
    end
    if s.hunting.watch then c.runner.status="BASH armed: watching GMCP room updates (IH 3/3)";refresh();return false,c.runner.status end
   end
  end
  if not s.target.name or s.target.dead or s.hunting.verified_generation~=s.target_generation then combat_v2_start_ih("verify bashing target");return false,"checking IH" end
 end
 if s.player.class=="Monk"and c.mental.tick(s,c.mental_sender or c.runner.sender or send,c.runner.paused_health) then c.runner_module.update_balance(c.runner);refresh();return false,"Telepathy equilibrium pending" end
 local ok,why=c.runner_module.tick(c.runner);c.mode=c.runner.mode;s.mode=c.mode
 if why=="cooldown" and not c.retry_timer then c.retry_timer=tempTimer(.35,function() c.retry_timer=nil;combat_v2_tick() end) end
 refresh();return ok,why
end
function combat_v2_set_mode(mode)
 mode=string.upper(mode or "OFF");if mode=="AUTO" or mode=="PVP" then mode="FULL_AUTO" end
 if not ({OFF=true,SHADOW=true,ASSIST=true,BASH=true,FULL_AUTO=true})[mode] then return false,"invalid mode" end
 local new_bash_intent=mode=="BASH" and c.mode~="BASH"
 if c.monk.cancel_flurry and mode~=c.mode then c.monk.cancel_flurry(c.current,"mode changed")end
 if mode~="BASH"and c.elementals then c.elementals.arm(c,false)end
 if mode=="OFF" then return combat_v2_stop() end
 cancel_ih();c.current.hunting.watch=nil
 if c.current.training_battle_ended then c.current.training_battle_ended=nil;c.current.mental=nil end
 c.current.dismount_stance=nil
 if mode=="SHADOW"then c.buffs.stop(c.current,"SHADOW; upkeep disarmed")end
 c.mode=mode;c.runner.mode=mode;c.current.mode=mode;c.runner.pending=nil;c.current.hunting.active=false
 c.current.hunting.area_auto_intent=mode=='BASH' or nil;c.current.hunting.area_auto_suspended=nil;c.current.hunting.area_auto=nil;c.current.hunting.area_auto_hold=nil;c.current.hunting.auto_certificate=nil
 if mode=="BASH" then
  -- Acquire the actual string list and its separate Known header together.
  -- Once per explicit OFF->BASH intent, never timer polling or learned guesses.
  local s=c.current
  local want_graft=(s.config or {}).earthcaller_graft_enabled~=false
  if new_bash_intent and s.connected and not s.player.dead and (tonumber(s.player.hp)or 0)>0
   and s.player.class=="Earthcaller" and (want_graft or not c.earthcaller.known(s,"quash"))
   and not c.class_router.barrier(s) then
   c.state.record(s,"class_query","native Quash/Graft discovery for new BASH intent")
   send("ab subjugation")
   send("ab subjugation quash details")
   if want_graft then send("ab subjugation graft details")end
   if (s.config or {}).earthcaller_optional_splinter~=false then send("ab subjugation splinter details")end
   if want_graft then send("osso count")end
   end
   -- Native list + explicit Known header are paired by existing ingress (5s).
   -- Once per new BASH intent; no timer/query loop or replayed capability.
   if new_bash_intent and s.connected and not s.player.dead and (tonumber(s.player.hp)or 0)>0
   and s.player.class=="Earthcaller" and (s.config or {}).earthcaller_reinforce_enabled~=false
   and not c.class_router.reinforce_known(s) and not c.class_router.barrier(s) then
   c.state.record(s,"class_query","native Reinforce discovery for new BASH intent")
   send("ab apocalyptia")
   send("ab apocalyptia reinforce details")
   end
  if c.supplies and (c.supplies_quiet==false or not c.supplies_data or not c.supplies_data.requested) then combat_v2_supplies("check")end
  local ok=c.bashing.start(c.current);if not ok then c.current.hunting.active=true;c.current.stop_reason=nil end
  c.current.hunting.verified_generation=nil
 end
 if not c.watch_timer and mode~="SHADOW" then c.watch_timer=tempTimer(1,watchdog) end
 return combat_v2_tick()
end
function combat_v2_reset_enemy_afflictions()
 local ok,why=c.tracker.clear_afflictions(c.current)
 if not ok then return false,why end
 c.runner.pending=nil
 if combat_v2_ui and combat_v2_ui.pages then combat_v2_ui.pages.enemy_afflictions=1 end
 c.state.record(c.current,"enemy_reset","cleared enemy afflictions/injury flags; preserved trauma and target")
 refresh();return true
end
-- Revalidate ONLY the current target generation against its original current
-- FULL. This is Core verification, not a manual target/route-intent change.
function combat_v2_reverify_current_target(id)
 local s=c.current
 if not tostring(id or''):match('^%d+$')then return false end
 if c.mode~='BASH'or c.runner.mode~='BASH'or not s.hunting.active or s.target.dead
  or tostring(s.target.name)~=tostring(id)or not c.areas.fresh(s)or s.hunting.area_recovery
  or not c.policy.allowed(s)then return false end
 local held=c.class_router.barrier(s);if held then return false end
 local picked=c.areas.pick(s,s.room.items,id)
 if tostring(picked)~=tostring(id)then return false end
 s.hunting.verified_generation=s.target_generation
 return true
end
function combat_v2_set_target(name)
 local s=c.current;name=tostring(name or ''):match('^%s*(.-)%s*$')
 if name~=''and not c.state.valid_target(name)then return false,'invalid target'end
 -- PvP/assist targeting keeps its existing API; only OFF/BASH enroll NPC intent.
 if name~=''and(c.mode=='OFF'or c.mode=='BASH')then
  local o=s.class_observations
  s.hunting.manual_target={query=name,room=s.room.id,area=s.room.area,character=s.policy.self_name,session=o and o.session,life=o and o.life}
  s.hunting.verified_generation=nil;s.hunting.area_dirty=true;s.hunting.watch=nil;c.runner.pending=nil
  if c.mode=='OFF'then c.state.set_target(s,name)end -- display only; BASH resolves numeric ID anew
  local id,why=c.areas.manual_pick(s,s.room.items)
  if id and not combat_v2_priority_held()then
   c.state.set_target(s,id);s.target.display_name=s.room.items[id].name
   s.hunting.target_name=s.target.display_name;s.hunting.verified_generation=s.target_generation
  end
  if c.mode=='BASH'then combat_v2_tick()end
  refresh()
  if s.hunting.manual_target and s.hunting.manual_target.hold then return false,s.hunting.manual_target.hold end
  return true,why or 'room-local target queued; fresh BASH FULL and later prompt required'
 end
 s.hunting.manual_target=nil
 local previous=s.target_generation;local ok,why=c.state.set_target(s,name)
 if ok then
  c.runner.pending=nil
  if s.target_generation~=previous then
   if c.monk.cancel_flurry then c.monk.cancel_flurry(s,'manual target changed')end
   s.hunting.verified_generation=nil;s.hunting.query=s.target.name;s.hunting.watch=nil;s.hunting.target_name=nil
   if not s.hunting.preset then s.hunting.killed_ids={}end
  end
 end
 refresh();return ok,why
end
function combat_v2_approve() local ok,why=c.runner_module.approve(c.runner);refresh();return ok,why end
function combat_v2_defense(cmd)
 local s=c.current;cmd=cmd~="" and cmd or "status"
 if cmd=="numb on"or cmd=="numb off"then return c.defense.numb_optin(c,cmd=="numb on")
 elseif cmd=="shift on"or cmd=="shift off"then return c.defense.shift_optin(c,cmd=="shift on")
 elseif cmd=="audit" then return c.defense.audit(s,c.defense_sender or send)
 elseif cmd=="setup" then combat_v2_stop("Explicit defensive FIRSTAID setup");return c.defense.setup(s,c.defense_sender or send)
 elseif cmd=="on" or cmd=="off" then s.config.defense_enabled=cmd=="on";refresh();return true
 elseif cmd~="status" then return false,"cv2 defense status|audit|setup|on|off" end
 local d=c.defense.plan(s);print("DEFENSE: "..d.phase.." (hold="..tostring(d.hold)..")")
 for channel,b in pairs(d.blocked)do print("FIRSTAID blocked "..channel.." curing "..b.aff.." at "..b.time)end
 for _,a in ipairs(d.proposals)do print("Proposed: "..a.command)end
 print("Class emergency skills require live AB verification; none auto-enabled")
 return true
end
function combat_v2_curatives(action)
 action=tostring(action or 'status'):lower():match('^%s*(.-)%s*$')
 if action==''then action='status'end
 if action=='catalog'then
  for _,entry in ipairs(c.combat_curatives.catalog())do
   print(entry.class..': '..entry.owner..'; executable=false; '..entry.note)
  end
  return true
 elseif action~='status'then return false,'cv2 curatives status|catalog'end
 local d=c.combat_curatives.status(c.current)
 print('CURATIVES: '..d.mode..'; passive='..tostring(d.passive)..'; protocols='..d.protocols..'; evidence='..d.evidence..'; '..d.summary)
 return true,d
end
function combat_v2_set_curing(on) local ok,why=c.curing.set(c.cure,c.current,on==true);refresh();return ok,why end
function combat_v2_reset_wait()
 -- Deliberate manual recovery; never release wait from a timer alone.
 if c.monk.cancel_flurry then c.monk.cancel_flurry(c.current,"reviewed reset")end
 c.defense.reset(c.current);c.mental.reset(c.current);c.runner.fault=nil;c.runner.waiting=false;c.runner.pending=nil;c.runner.last_send=-100;c.runner.status="manually reset";c.state.record(c.current,"reset","manual waiting reset");refresh()
end
function combat_v2_propose() local a=c.runner_module.propose(c.runner);refresh();return a end
function combat_v2_observe(e)
 local ok,why=c.tracker.apply(c.current,e)
 if ok then c.state.record(c.current,"observation",e.kind);combat_v2_tick() else refresh() end
 return ok,why
end
function combat_v2_track(kind,key,value)
 local e={kind=kind,target=c.current.target.name,source="manual",confidence=1,generation=c.current.target_generation}
 if kind=="limb" or kind=="damage" then e.limb=key;e.amount=tonumber(value)
 elseif kind=="parry" then e.limb=key
 elseif kind=="aff" then e.kind="affliction";e.name=key;if value~="on" and value~="off" then return false,"use aff NAME on|off" end;e.value=value=="on"
 elseif kind=="broken" or kind=="mangled" or kind=="crippled" then e.limb=key;if value~="on" and value~="off" then return false,"use MARKER LIMB on|off" end;e.value=value=="on"
 elseif kind=="prone" or kind=="shield" or kind=="rebounding" then if key~="on" and key~="off" then return false,"use "..kind.." on|off" end;e.value=key=="on"
 else return false,"track limb/damage LIMB NUMBER; aff NAME on|off; parry LIMB|none; prone/shield/rebounding on|off; broken/crippled/mangled LIMB on|off" end
 return combat_v2_observe(e)
end
function combat_v2_set_route(route)
 if not ({legs=true,arms=true,head=true,torso=true,balanced=true})[route] then return false,"route legs|arms|head|torso|balanced" end
 c.current.config.route=route;c.runner.pending=nil;c.state.record(c.current,"route",route);refresh();return true
end
function combat_v2_config(key,value)
 if key=="pvp_stance" or key=="finish_stance" then if not ({eagle=true,cobra=true,dragon=true,tiger=true,wolf=true,scorpion=true,manual=true})[value] then return false,"stance eagle|cobra|dragon|tiger|wolf|scorpion|manual" end;c.current.config[key]=value;c.runner.pending=nil;refresh();return true end
 if key=="kaido" then if value~="on" and value~="off" then return false,"kaido on|off" end;c.mental.state(c.current).kaido=value=="on";return true end
 if key=="mindlock" then if value~="on" and value~="off" then return false,"mindlock on|off" end;c.mental.state(c.current).enabled=value=="on";return true end
 if key=="training_reports" then
  if value=="off" then c.current.training=nil;return true end
  if value~="on" or not c.current.target.name then return false,"select a target; training_reports on|off" end
  local present=false;for _,item in pairs(c.current.room.items)do if tostring(item.name):lower()=="a runed target dummy" then present=true end end
  if not present then return false,"No reporting runed target dummy in this room" end
  c.current.training={enabled=true,target=c.current.target.name,generation=c.current.target_generation,room=c.current.room.id};return true
 end
 if key=="group_web" then if value~="on" and value~="off" then return false,"group_web on|off" end;c.current.policy.group_web=value=="on";c.current.policy.web.at=nil;combat_v2_tick();return true end
 if key=="estimate_trauma" then
  if value~="on" and value~="off" then return false,"estimate_trauma on|off" end
  c.current.config.estimate_trauma=value=="on";return true
 end
 local bounds={defense_health_pause={1,94},defense_health_resume={2,100},defense_mana_reserve={0,90},defense_kai_reserve={0,80},health_pause={1,95},health_resume={2,100},ack_timeout={2,60},parry_ttl={1,60},parry_min_confidence={0,1},kick_trauma={0,100},punch_trauma={0,100},boost_kick_trauma={0,100},boost_punch_trauma={0,100}}
 local b=bounds[key];local n=tonumber(value)
 if not b or not n or n~=n or n<b[1] or n>b[2] then return false,"invalid config value/key" end
 local cfg=c.current.config
 if key=="defense_health_pause" and n>=(cfg.defense_health_resume or 65) or key=="defense_health_resume" and n<=(cfg.defense_health_pause or 45) then return false,"defense resume must exceed pause" end
 if key=="health_pause" and n>=cfg.health_resume or key=="health_resume" and n<=cfg.health_pause then return false,"resume must exceed pause" end
 cfg[key]=n;c.state.record(c.current,"config",key.."="..n);return true
end
function combat_v2_status()
 local s=c.current;print("Combat V2 "..c.mode.." route="..s.config.route.." target="..tostring(s.target.name).." status="..tostring(c.runner.status))
 print("sent="..s.stats.sent.." observations="..s.stats.observed.." kills="..s.hunting.kills.." queued="..#s.hunting.queue.." last vitals="..tostring(s.vitals_at))
 local v=gmcp and gmcp.Char and gmcp.Char.Vitals or {};print("GMCP leftwield="..tostring(v.leftwield).." ("..tostring(v.leftwield_name)..") rightwield="..tostring(v.rightwield).." ("..tostring(v.rightwield_name)..")")
 local e=s.earthcaller and c.earthcaller.state(s);local w=e and e.native and e.native.wield or {};print("Earthcaller wield_left="..tostring(w.left and w.left.token).." wield_right="..tostring(w.right and w.right.token))
 local d=c.combat_curatives.status(s);print('curatives='..d.mode..' passive; FIRSTAID routine owner; verified protocols='..d.protocols)
end
function combat_v2_trace(n)
 local h=c.current.history;n=math.min(100,math.max(1,tonumber(n) or 12))
 for i=math.max(1,#h-n+1),#h do local e=h[i];print(tostring(e.time).." "..e.kind.." ["..tostring(e.target).."] "..tostring(e.detail)) end
end
c.handlers={}
local survival_events={}
local function handler(event,fn)
 local id=registerAnonymousEventHandler(event,fn);c.handlers[#c.handlers+1]=id
 survival_events[#survival_events+1]={id=id,event=event,fn=fn}
end
handler("gmcp.Char.Status",function()class_ingress("Char.Status",gmcp.Char.Status);buff_snapshot("gmcp.Char.Status");c.buffs.race_status(c.current,(gmcp.Char.Status or {}).race);c.defense.numb_observe(c,"status",gmcp.Char.Status);combat_v2_tick()end)
handler("gmcp.Char.Vitals",function()
 -- Char.Status is normally emitted only at login/class changes, so a mid-
 -- connection reload otherwise waits forever. A genuinely new Vitals event
 -- may bridge the existing Status payload only when exact character/class,
 -- connection, life, and current native scope all agree. Its distinct source
 -- keeps this evidence honest: it is not presented as a new Status event.
 local o=c.current.class_observations;local status=gmcp.Char and gmcp.Char.Status or {}
 local expected=tostring(c.current.policy and c.current.policy.self_name or ''):lower()
 local observed=tostring(status.name or ''):lower()
 if o and not o.class and c.current.connected==true and not c.current.player.dead
  and type(status.class)=='string'and status.class~=''
  and status.class==c.current.player.class and expected~=''and observed==expected then
  class_ingress("Char.Status.LiveHandoff",status)
 end
 class_ingress("Char.Vitals",gmcp.Char.Vitals);buff_snapshot("gmcp.Char.Vitals");c.state.sync_gmcp(c.current,gmcp);if c.current.player.dead then if c.minigames then c.minigames.stop("dead; minigames disabled")end;c.current.hunting.manual_target=nil;c.current.hunting.manual_certificate=nil end;if c.current.player.dead and c.current.hunting.area_auto_intent then c.current.hunting.area_auto_suspended='dead; fresh BASH intent required';c.current.hunting.auto_certificate=nil;c.current.hunting.verified_generation=nil end;c.buffs.vitals(c.current,gmcp.Char.Vitals or {});c.buff_sensory_vitals(gmcp.Char.Vitals or {});c.defense.numb_observe(c,"vitals",gmcp.Char.Vitals);combat_v2_tick()
end)
for _,kind in ipairs({"Groups","List"})do
 local event="gmcp.Char.Skills."..kind
 handler(event,function()class_ingress("Char.Skills."..kind,gmcp.Char.Skills[kind]);buff_snapshot(event);c.defense.numb_observe(c,kind=="List"and"skills"or"groups",gmcp.Char.Skills[kind]);combat_v2_tick()end)
end
handler("sysDisconnectionEvent",function()
 if c.minigames then c.minigames.disconnect()end
 class_ingress("sysDisconnectionEvent")
 c.defense.numb_observe(c,"disconnect")
 if c.walker_boot then c.walker_boot.revoke(c,"disconnected; walking disabled")end
 c.areas.invalidate(c.current);c.current.hunting.manual_target=nil;c.current.hunting.manual_certificate=nil;c.current.hunting.defensive_refresh=nil
 if c.current.hunting.area_auto_intent then c.current.hunting.area_auto_suspended='disconnected; fresh BASH intent required';c.current.hunting.auto_certificate=nil;c.current.hunting.verified_generation=nil end
 if c.monk.cancel_flurry then c.monk.cancel_flurry(c.current,"disconnect")end
 c.buffs.stop(c.current,"disconnect; upkeep disarmed");buff_invalidate();local b=c.buffs.state(c.current);b.defs_known=false;b.defs_at=nil
 c.current.defense=nil;local mental_disarmed=c.current.mental and c.current.mental.enabled==false;c.current.mental=nil;if mental_disarmed then c.mental.state(c.current).enabled=false end;c.current.training=nil;c.current.connected=false;c.cure.enabled=false;c.cure.status="disconnected"
 c.current.policy.players_known=false;c.current.policy.web.at=nil;cancel_ih()
 if c.mode=="BASH" then if c.runner.waiting then c.runner.fault="Disconnected during attack; cv2 reset after review" end;c.runner.status="BASH paused: disconnected";refresh()
 else combat_v2_stop("disconnected") end
end)
handler("gmcp.Char.Name",function() c.current.policy.self_name=tostring((gmcp.Char.Name or {}).name or ""):lower() end)
handler("gmcp.Room.Players",function() c.policy.players(c.current,gmcp.Room.Players);combat_v2_tick() end)
handler("gmcp.Room.AddPlayer",function() c.policy.player_add(c.current,gmcp.Room.AddPlayer);combat_v2_tick() end)
handler("gmcp.Room.RemovePlayer",function() c.policy.player_remove(c.current,gmcp.Room.RemovePlayer);combat_v2_tick() end)
local function collection(kind)
 handler("gmcp.Char."..kind..".List",function()
  class_ingress("Char."..kind..".List",gmcp.Char[kind].List)
  if kind=="Defences"then buff_snapshot();c.buffs.sync(c.current,"List",gmcp.Char[kind].List)end
  if kind=="Afflictions"then c.buffs.affliction_flags(c.current,"List",gmcp.Char[kind].List);c.buff_sensory_source.afflictions_known=type(gmcp.Char[kind].List)=="table"end
  local dest=kind=="Afflictions" and "afflictions" or "defences";local t={}
  for _,a in ipairs(gmcp.Char[kind].List or {}) do local n=type(a)=="table" and a.name or a;if n then t[c.defense.key(n)]=true end end
  c.current.player[dest]=t
  if kind=="Afflictions" then c.current.player.prone=(t.prone or t.fallen) and true or false end
  c.defense.numb_observe(c,kind=="Defences"and"defences_list"or"afflictions",gmcp.Char[kind].List)
  combat_v2_tick()
 end)
 handler("gmcp.Char."..kind..".Add",function()
  class_ingress("Char."..kind..".Add",gmcp.Char[kind].Add)
  if kind=="Defences"then buff_snapshot();c.buffs.sync(c.current,"Add",gmcp.Char[kind].Add)end
  if kind=="Afflictions"then c.buffs.affliction_flags(c.current,"Add",gmcp.Char[kind].Add)end
  local a=gmcp.Char[kind].Add;local n=type(a)=="table" and a.name or a
  if n then n=c.defense.key(n);c.current.player[kind=="Afflictions" and "afflictions" or "defences"][n]=true end
  if kind=="Afflictions" and (n=="prone" or n=="fallen") then c.current.player.prone=true end
  c.defense.numb_observe(c,kind=="Defences"and"defences_add"or"afflictions_delta",gmcp.Char[kind].Add)
  combat_v2_tick()
 end)
 handler("gmcp.Char."..kind..".Remove",function()
  class_ingress("Char."..kind..".Remove",gmcp.Char[kind].Remove)
  if kind=="Defences"then buff_snapshot();c.buffs.sync(c.current,"Remove",gmcp.Char[kind].Remove)end
  if kind=="Afflictions"then c.buffs.affliction_flags(c.current,"Remove",gmcp.Char[kind].Remove)end
  local a=gmcp.Char[kind].Remove;local values=type(a)=="table" and (a.name and {a.name} or a) or {a}
  for _,n in ipairs(values) do
   n=c.defense.key(n);c.current.player[kind=="Afflictions" and "afflictions" or "defences"][n]=nil
   c.defense.numb_observe(c,kind=="Defences"and"defences_remove"or"afflictions_delta",n)
   if kind=="Afflictions" and (n=="prone" or n=="fallen") then local aff=c.current.player.afflictions;c.current.player.prone=(aff.prone or aff.fallen) and true or false end
  end
  combat_v2_tick()
 end)
end
collection("Afflictions");collection("Defences")
handler("gmcp.Char.Items.List",function()
 class_ingress("Char.Items.List",gmcp.Char.Items.List)
 local changed=c.bashing.items(c.current,gmcp.Char.Items.List);if c.walker_boot then c.walker_boot.items(c,gmcp.Char.Items.List)end;combat_v2_ih_result()
 local s=c.current;local scan=s.hunting.ih
 if changed and c.mode=="BASH" and not (scan and scan.active) and s.hunting.verified_generation==s.target_generation and s.target.name and not s.room.items[tostring(s.target.name)] then
  s.stop_reason="target left room; confirmation required";combat_v2_tick()
 end
 if changed then combat_v2_tick() else refresh() end
end)
for _,kind in ipairs({"Add","Update"})do
 local item_kind=kind
 handler("gmcp.Char.Items."..item_kind,function()class_ingress("Char.Items."..item_kind,gmcp.Char.Items[item_kind]);if c.bashing.item_changed(c.current,gmcp.Char.Items[item_kind],item_kind=="Add")then combat_v2_tick()end end)
end
handler("gmcp.Char.Items.Remove",function() class_ingress("Char.Items.Remove",gmcp.Char.Items.Remove);c.bashing.item_removed(c.current,gmcp.Char.Items.Remove);combat_v2_tick() end)
handler("gmcp.Room.Info",function()
 class_ingress("Room.Info",gmcp.Room.Info)
 local s=c.current;local info=gmcp.Room.Info or {};local old_area=s.room.area;local changed=c.policy.room(s,info);local scope_changed=changed or old_area~=s.room.area
 local automatic,auto_reason=c.areas.auto_scope(s)
 if automatic and not auto_reason and not c.policy.area_allowed(s)and s.policy.denied~=s.policy.visit then c.policy.approve(s,s.policy.visit,true)end
 local encounter=s.hunting.encounter
 c.areas.invalidate(s,encounter and (info.num==nil or tostring(encounter.room)==tostring(info.num))and (info.area==nil or encounter.area==info.area))
 if c.walker_boot then c.walker_boot.room(c,info,changed)end
 if automatic and auto_reason and s.hunting.entry then s.hunting.entry.done=true;cancel_ih()end
 if changed and c.monk.cancel_flurry then c.monk.cancel_flurry(s,"room changed")end
 if scope_changed then
  s.hunting.auto_certificate=nil;s.hunting.watch=nil;s.hunting.manual_target=nil
  if s.hunting.preset then s.hunting.query=nil;s.hunting.target_name=nil end
  s.training=nil;s.room.items={};s.hunting.killed_ids={};s.hunting.verified_generation=nil;cancel_ih()
  if c.mode=="BASH" then c.state.set_target(s,"");c.runner.pending=nil end
 end
 combat_v2_tick()
end)
handler("combat_v2.observation",function(_,kind,target,key,value,confidence)
 local e={kind=kind,target=target,source="integration",confidence=tonumber(confidence) or 1}
 if kind=="limb" or kind=="damage" then e.limb=key;e.amount=tonumber(value)
 elseif kind=="affliction" then e.name=key;e.value=value
 elseif kind=="parry" then e.limb=key
 elseif kind=="broken" or kind=="mangled" or kind=="crippled" then e.limb=key;e.value=value
 else e.value=value end
 combat_v2_observe(e)
end)
local survival_line=function()
 local text=line or matches[1]
 if c.minigames then c.minigames.line(text)end
 if raiseEvent then raiseEvent("operator.reset.firstaid.text",text)end
 class_ingress("native.text",text)
 c.buff_sensory_text(text)
 buff_snapshot()
 c.buffs.text(c.current,text)
 c.defense.numb_observe(c,"text",text)
 c.defense.text(c.current,text)
 c.mental.text(c.current,text)
 c.areas.text(c.current,text)
 local _,needs_full=c.areas.received_attack(c.current,text)
 if needs_full then
  local s=c.current;local w=s.walker or {};local scan=s.hunting.ih
  local used=s.hunting.defensive_refresh
  local safe=c.policy.allowed(s)
  if safe and c.mode=='BASH'and not s.player.dead and (tonumber(s.player.hp)or 0)>0
   -- Active consent and completed inspection metadata are not query owners.
   -- A held living NPC may need fresh evidence before normal WALK can resume.
   and not combat_v2_priority_held()and not(c.runner.pending or c.runner.fault)
   and not(c.convenience and (c.convenience.busy(c)or c.convenience.hold(c)))
   and not(c.restock_module and c.restock_module.movement_reserved(c))
   and not(c.lunch_boot and c.lunch_boot.busy(c))
   and not(w.offer or w.pending or w.dispatching or w.physical_dispatch or w.arrival_hold or w.restock_checkpoint or w.rescan or w.fault)
   and not c.ih_timer and not(scan and (scan.active or scan.pending or scan.invalidated))
   and not(used and used.room==s.room.id and used.area==s.room.area)then
   -- One ordinary finite three-attempt IH budget per room/session. A FULL
   -- response cannot recycle it; only scope/session invalidation resets it.
   s.hunting.defensive_refresh={room=s.room.id,area=s.room.area}
   combat_v2_start_ih("supported attacker requires fresh FULL",true,true)
  end
 end
 if c.policy.text(c.current,text) then combat_v2_tick();refresh();return end
 if c.bashing.ih_text(c.current,text) then combat_v2_ih_result();refresh();return end
 c.events.event(c.current,text);c.class_observers.text_lifecycle(c.current);combat_v2_tick()
end
c.line_trigger=tempRegexTrigger("^.*$",survival_line)
local survival_prompt
if type(tempPromptTrigger)=="function" then
  survival_prompt=function()
  if raiseEvent then raiseEvent("operator.reset.firstaid.prompt")end
  class_ingress("native.prompt")

  buff_snapshot()
  c.buff_sensory_prompt()
  c.defense.numb_observe(c,"prompt");if c.emergency_numb.pending then combat_v2_tick()end
  local scan=c.current.hunting.ih
  if scan and scan.active and scan.pending and scan.responded and not scan.invalidated and scan.items==c.current.room.items and (not c.current.hunting.preset or c.areas.fresh(c.current))then
   scan.prompt_ready=true;c.current.hunting.area_recovery=nil;combat_v2_ih_result()
  end
  c.buffs.on_prompt(c.current);if c.buffs.has_work(c.current)then combat_v2_tick()end
  if c.gui.render_prompt then c.gui.render_prompt(c.current,c.runner) end
 end
 c.prompt_trigger=tempPromptTrigger(survival_prompt)
end
c.defense.numb_observers(c,true)
for _,id in ipairs(c.buff_aliases or {})do killAlias(id)end
c.buff_aliases={
 tempAlias([[^defup(?:\s+(.*))?$]],function()local ok,why=combat_v2_buffs("defup",matches[2] or "");if not ok then print(why)end end),
 tempAlias([[^defkeep(?:\s+(.*))?$]],function()local arg=matches[2]or"status";local ok,why=combat_v2_buffs(arg=="status"and"status"or"keep",arg);if not ok then print(why)end end)
}

-- Explicit session-only permission; no tick, planner, cached replay or sender.
function combat_v2_numb(action)
 local action=tostring(action or 'status'):lower():match('^%s*(.-)%s*$')
 if action==''then action='status'end
 if action=='status'then local ok,why=c.defense.numb_status(c);if ok then print(why)end;return ok,why end
 if action~='on'and action~='off'then return false,'cv2 numb on|off|status'end
 local ok,why=c.defense.numb_optin(c,action=='on')
 why=why or (action=='off'and 'NUMB disarmed; issued commitments retained'or 'NUMB armed for this session; no routine cast')
 if ok then print(why)end
 return ok,why
end

c.alias=tempAlias([[^cv2(?:\s+(.*))?$]],function()
 local arg=(matches[2] or ""):match("^%s*(.-)%s*$");local cmd,rest=arg:match("^(%S+)%s*(.*)$");cmd=(cmd or "status"):lower();rest=rest or ""
 local ok,why=true,nil
 if cmd=="target" then ok,why=combat_v2_set_target(rest)
 elseif cmd=="approve" then ok,why=combat_v2_approve()
 elseif cmd=="games"or cmd=="poker"or cmd=="farkle"then ok,why=c.minigames.command(cmd,rest);if ok then print(why)end
 elseif cmd=="stop" or cmd=="off" then combat_v2_stop()
 elseif cmd=="walk"then ok,why=combat_v2_walk(rest)
 elseif cmd=="enemy" then if rest=="reset" then ok,why=combat_v2_reset_enemy_afflictions() else ok,why=false,"cv2 enemy reset" end
 elseif cmd=="supplies"then ok,why=combat_v2_supplies(rest~=""and rest or"status")
 elseif cmd=="globe"then ok,why=combat_v2_globe(rest~=""and rest or"status")
 elseif cmd=="restock"then if combat_v2_restock then ok,why=combat_v2_restock(rest~=""and rest or"status")else ok,why=false,"RESTOCK module unavailable"end
 elseif cmd=="defup"then ok,why=combat_v2_buffs("defup",rest)
 elseif cmd=="defkeep"then ok,why=combat_v2_buffs("keep",rest)
 elseif cmd=="defs"or cmd=="defences"then ok,why=combat_v2_buffs("show",rest)
 elseif cmd=="class"then print(c.class_router.status(c.current))
 elseif cmd=="numb"then ok,why=combat_v2_numb(rest)
 elseif cmd=="curatives"then ok,why=combat_v2_curatives(rest)
 elseif cmd=="defense" then ok,why=combat_v2_defense(rest)
 elseif cmd=="curing" then if rest=="on" or rest=="off" then ok,why=combat_v2_set_curing(rest=="on") else ok,why=false,"cv2 curing on|off" end
 elseif cmd=="reload" then dofile(root.."bootstrap.lua")
 elseif cmd=="reset" then combat_v2_reset_wait()
 elseif cmd=="status" then combat_v2_status()
 elseif cmd=="attackers"then
  for _,e in ipairs(c.current.hunting.potential_attackers or {})do print(tostring(e.at).." "..tostring(e.name).." ["..tostring(e.room).." / "..tostring(e.area).."] "..e.reason)end
 elseif cmd=="trace" then combat_v2_trace(rest)
 elseif cmd=="ih" then ok,why=combat_v2_start_ih("manual IH verification",true)
 elseif cmd=="area" then if rest=="yes" or rest=="no" then ok,why=combat_v2_area_approve(c.current.policy.visit,rest=="yes") else ok,why=combat_v2_area_preset(rest) end
 elseif cmd=="areas" then c.policy.request_areas(c.current);send("areas")
 elseif cmd=="web" then c.policy.request_web(c.current);send("web members")
 elseif cmd=="route" then ok,why=combat_v2_set_route(rest)
 elseif cmd=="config" then local k,v=rest:match("^(%S+)%s+(%S+)$");ok,why=combat_v2_config(k,v)
 elseif cmd=="track" then local k,a,b=rest:match("^(%S+)%s*(%S*)%s*(%S*)$");ok,why=combat_v2_track(k,a,b)
 elseif cmd=="queue" then
  local sub,name=rest:match("^(%S+)%s*(.*)$");sub=sub or "list"
  if sub=="add" then ok,why=c.bashing.add(c.current,name)
  elseif sub=="clear" then c.current.hunting.queue={};print("Queue cleared")
  elseif sub=="next" then if c.walker_boot then c.walker_boot.revoke(c,"manual queue next")end;if c.walker_boot and c.walker_boot.held(c)then print("WALK location unresolved");return end;if c.monk.cancel_flurry then c.monk.cancel_flurry(c.current,"manual queue next")end; ok,why=c.bashing.next(c.current,true);if ok then combat_v2_tick() elseif c.mode=="BASH" then c.current.hunting.active=true;c.current.stop_reason=nil;combat_v2_start_ih("queue empty") else combat_v2_stop(why) end
  elseif sub=="list" then print("Queued: "..table.concat(c.current.hunting.queue,", "))
  else ok,why=false,"cv2 queue add NAME | list | next | clear" end
 elseif cmd=="help" then if c.gui.show_help then c.gui.show_help() else print("Help GUI unavailable; see docs/backend.md") end
 else ok,why=combat_v2_set_mode(cmd) end
 if not ok and why then print(why) end
end)
c.target_alias=tempAlias([[^t(?:\s+(.*))?$]],function() local ok,why=combat_v2_set_target(matches[2] or "");if not ok then print(why) end end)
cancel_ih()
local cached_connected,cached_vitals=c.current.connected,c.current.vitals_at
c.state.sync_gmcp(c.current,gmcp or {})
c.current.connected=cached_connected;c.current.vitals_at=cached_vitals
if getConnectionInfo then local _,_,connected=getConnectionInfo();if not connected then c.current.connected=false end end
if c.elementals then c.elementals.detach(c)end
c.elementals=dofile(root.."elementals.lua");c.elementals.arm(c,false)
c.gui.create();refresh()
if c.supplies then c.supplies.detach(c)end
c.containers_required=true
c.containers=dofile(root.."containers.lua")
c.ledger=dofile(root.."ledger.lua")
c.supplies=dofile(root.."supplies.lua")
-- Publish once per admitted bootstrap, before the survival IO census binds it.
-- Every audit/late reply resolves the same canonical, subsequently guarded field.
c.supplies_sender=function(command)assert(command=="fluidcache"or command=="ic"or command=="fc missing"or command=="ic missing","Read-only supply command rejected");return send(command)end
c.supplies.bind_containers(c,function(command)return send(command)end)
c.supplies.attach(c)
local convenience_file=io.open(root.."convenience-settings.json","r");if convenience_file then convenience_file:close();local ok,why=convenience.attach(c);if not ok then print("Convenience: "..tostring(why))end end
if operator_reset_off and c.travel then c.travel.reconcile_begin() end
c.walker_boot=dofile(root.."walker_boot.lua");c.walker_boot.attach(c)
-- Optional during composed development; shipped modules are manifest-required.
local function optional_module(name)
 local f=io.open(root..name..".lua","r");if f then f:close();return dofile(root..name..".lua")end
end
c.restock_module=optional_module("restock")
c.restock_boot=optional_module("restock_boot")
if c.restock_module and c.restock_boot then c.restock_boot.attach(c)end
c.operator_reset=reset_support
c.release_lock=optional_module("release_lock")
if c.release_lock then local ok,why=c.release_lock.attach(c);if not ok then print("UNLOCK: "..tostring(why))end end
c.restock_retry=optional_module("restock_retry")
if c.restock_retry then local ok,why=c.restock_retry.attach(c);if not ok then print("RESTOCK RETRY: "..tostring(why))end end

c.tour_boot=dofile(root.."tour_boot.lua");c.tour_boot.attach(c)
c.tour_picker_boot=dofile(root.."tour_picker_boot.lua");c.tour_picker_boot.attach(c)

reset_support.attach_reset_lifecycle(c)
do
 local ok,why=pcall(function()
  local binder=dofile(root.."survival_boot.lua")
  local escape=dofile(root.."bash_escape.lua")
  local api,report=binder.attach(c,c.survival_module,escape,survival_events,survival_line,survival_prompt,survival_reload_token)
  c.survival_status="bound, passive; new WALK grant and fresh session facts required"
  c.survival_binding_report=report
 end)
 if not ok then
  c.survival_status="UNAVAILABLE: "..tostring(why)
  print("Survival framework "..c.survival_status)
 end
end
print("Combat V2 backend ready (OFF). t NAME; cv2 bash / pvp / assist; cv2 help; cv2 trace.")

