// Supabase Edge Function: genuine Claude API proxy. Keep ANTHROPIC_API_KEY in Supabase secrets.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type"};
serve(async(req)=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 try{
  const key=Deno.env.get("ANTHROPIC_API_KEY");
  if(!key) return new Response(JSON.stringify({error:"AI is not configured. Add ANTHROPIC_API_KEY to Supabase Edge Function secrets."}),{status:503,headers:{...cors,"Content-Type":"application/json"}});
  const body=await req.json(); const messages=Array.isArray(body.messages)?body.messages:[];
  const safe=messages.filter((m:any)=>["user","assistant"].includes(m.role)&&typeof m.content==="string").slice(-20);
  if(!safe.length) return new Response(JSON.stringify({error:"Send a message to begin."}),{status:400,headers:{...cors,"Content-Type":"application/json"}});
  const response=await fetch("https://api.anthropic.com/v1/messages",{method:"POST",headers:{"x-api-key":key,"anthropic-version":"2023-06-01","content-type":"application/json"},body:JSON.stringify({model:Deno.env.get("ANTHROPIC_MODEL")||"claude-3-5-haiku-latest",max_tokens:900,system:"You are DebateSphere AI, a supportive academic debate assistant for students. Help brainstorm topics, explain difficult ideas in simple English, organize evidence-based supporting and opposing arguments, suggest respectful counterarguments, and improve clarity. Encourage critical thinking, fairness, and reliable sources. Do not fabricate citations or facts. Keep answers clear, balanced, and age-appropriate. If asked about app actions you cannot perform, explain the limitation honestly.",messages:safe})});
  const result=await response.json();
  if(!response.ok) return new Response(JSON.stringify({error:result?.error?.message||"The AI provider returned an error."}),{status:response.status,headers:{...cors,"Content-Type":"application/json"}});
  const reply=(result.content||[]).filter((x:any)=>x.type==="text").map((x:any)=>x.text).join("\n");
  return new Response(JSON.stringify({reply}),{headers:{...cors,"Content-Type":"application/json"}});
 }catch(e){return new Response(JSON.stringify({error:e.message||"Unexpected AI service error."}),{status:500,headers:{...cors,"Content-Type":"application/json"}})}
});
