import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
const cfg=window.RIFFLY_CONFIG||{};
const ready=Boolean(cfg.supabaseUrl&&cfg.supabaseAnonKey);
const supabase=ready?createClient(cfg.supabaseUrl,cfg.supabaseAnonKey,{auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}}):null;
const $=s=>document.querySelector(s);
const status=(msg)=>{const el=$('#cloud-status');if(el)el.textContent=msg};
const emit=(name,detail={})=>window.dispatchEvent(new CustomEvent(name,{detail}));
async function session(){if(!supabase)return null;const {data}=await supabase.auth.getSession();return data.session}
async function refreshCatalog(){if(!supabase)return;const {data,error}=await supabase.from('tracks').select('id,title,duration_seconds,audio_path,cover_url,artists(name)').eq('published',true).eq('rights_confirmed',true).order('created_at',{ascending:false}).limit(100);
 if(error){console.warn('Riffly catalog:',error.message);return}
 const rows=[];for(const t of data||[]){const {data:signed,error:e}=await supabase.storage.from('music').createSignedUrl(t.audio_path,3600);if(e)continue;rows.push({id:'cloud-'+t.id,name:t.title,artist:t.artists?.name||'Riffly artist',duration:t.duration_seconds||0,liked:false,url:signed.signedUrl,cloudId:t.id,cover:t.cover_url||null})}
 emit('riffly:catalog',rows);
}
async function loadAccount(){if(!supabase){status('Connect Supabase to enable online accounts and the shared catalogue.');return}const s=await session();status(s?'Signed in as '+s.user.email:'Not signed in');$('#auth-signout').hidden=!s;$('#auth-submit').textContent='Sign in';if(s)await refreshCatalog()}
function open(){if(!ready){status('Supabase is not configured yet. Add your project URL and anon key to config.js.');}else loadAccount();$('#account-dialog').showModal()}
$('#profile')?.addEventListener('click',open);
$('#auth-submit')?.addEventListener('click',async e=>{e.preventDefault();if(!supabase){status('Add your Supabase URL and anon key to config.js first.');return}const email=$('#auth-email').value.trim(),password=$('#auth-password').value;if(!email||!password){status('Enter your email and password.');return}status('Connecting…');const mode=$('#auth-mode').value;const result=mode==='signup'?await supabase.auth.signUp({email,password}):await supabase.auth.signInWithPassword({email,password});if(result.error){status(result.error.message);return}status(mode==='signup'?'Account created. Check your email if confirmation is enabled.':'Signed in. Loading your music…');await loadAccount()});
$('#auth-mode')?.addEventListener('change',e=>{$('#auth-submit').textContent=e.target.value==='signup'?'Create account':'Sign in'});
$('#auth-signout')?.addEventListener('click',async()=>{await supabase?.auth.signOut();status('Signed out');$('#auth-signout').hidden=true;emit('riffly:cloud-signed-out')});
if(supabase){supabase.auth.onAuthStateChange((_event,s)=>{status(s?'Signed in as '+s.user.email:'Not signed in')});}
window.RifflyCloud={ready,refreshCatalog,session,supabase};
window.addEventListener('load',()=>{if(ready)loadAccount()});
