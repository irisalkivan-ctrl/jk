import React, { useEffect, useMemo, useRef, useState } from "react";
import { createRoot } from "react-dom/client";
import { Activity, AudioLines, FolderOpen, Library, Mic2, Pause, Play, Plus, Radio, Search, Settings2, SlidersHorizontal, Volume2 } from "lucide-react";
import "./style.css";

type ID = "A" | "B" | "C" | "D";
type Track = { name: string; url: string; duration: number; peaks: number[] };
type Deck = { id: ID; track: Track | null; playing: boolean; position: number; volume: number; low: number; mid: number; high: number };
const ids: ID[] = ["A","B","C","D"];
const initial: Deck[] = ids.map(id => ({id,track:null,playing:false,position:0,volume:82,low:0,mid:0,high:0}));
const time = (n:number) => Math.floor((n||0)/60).toString().padStart(2,"0")+":"+Math.floor((n||0)%60).toString().padStart(2,"0");

function App() {
 const [decks,setDecks]=useState<Deck[]>(initial),[library,setLibrary]=useState<Track[]>([]);
 const [cross,setCross]=useState(50),[master,setMaster]=useState(82),[query,setQuery]=useState(""),[tab,setTab]=useState("BROWSER"),[ready,setReady]=useState(false);
 const audio=useRef<Record<ID,HTMLAudioElement|null>>({A:null,B:null,C:null,D:null});
 const ctx=useRef<AudioContext|null>(null);
 const nodes=useRef<Record<string,{gain:GainNode,low:BiquadFilterNode,mid:BiquadFilterNode,high:BiquadFilterNode}>>({});
 const visible=useMemo(()=>library.filter(t=>t.name.toLowerCase().includes(query.toLowerCase())),[library,query]);
 const setDeck=(id:ID,p:Partial<Deck>)=>setDecks(old=>old.map(d=>d.id===id?{...d,...p}:d));
 const ensure=async()=>{if(!ctx.current)ctx.current=new AudioContext();if(ctx.current.state==="suspended")await ctx.current.resume();setReady(true)};
 const connect=async(id:ID)=>{await ensure();const el=audio.current[id],c=ctx.current;if(!el||!c||nodes.current[id])return;const source=c.createMediaElementSource(el),low=c.createBiquadFilter(),mid=c.createBiquadFilter(),high=c.createBiquadFilter(),gain=c.createGain();low.type="lowshelf";low.frequency.value=180;mid.type="peaking";mid.frequency.value=1000;mid.Q.value=.8;high.type="highshelf";high.frequency.value=7000;source.connect(low);low.connect(mid);mid.connect(high);high.connect(gain);gain.connect(c.destination);nodes.current[id]={gain,low,mid,high};};
 const apply=(d:Deck)=>{const n=nodes.current[d.id];if(!n)return;const left=d.id==="A"||d.id==="C",pan=left?(cross<=50?1:(100-cross)/50):(cross>=50?1:cross/50);n.gain.gain.value=d.volume/100*master/100*pan;n.low.gain.value=d.low;n.mid.gain.value=d.mid;n.high.gain.value=d.high;};
 useEffect(()=>{decks.forEach(apply)},[decks,cross,master]);
 const load=(id:ID,t:Track)=>{setDeck(id,{track:t,playing:false,position:0});window.setTimeout(()=>{const el=audio.current[id];if(el){el.src=t.url;el.load()}},0)};
 const add=async(files:FileList|File[],target:ID="A")=>{const list=Array.from(files).filter(f=>f.type.startsWith("audio/")||/\.(mp3|wav|flac|m4a|ogg|aac)$/i.test(f.name));const made=await Promise.all(list.map(async f=>{let peaks=Array.from({length:160},(_,i)=>12+(i*37+f.size*(i+3))%75);try{const c=ctx.current||new AudioContext(),b=await c.decodeAudioData((await f.arrayBuffer()).slice(0)),a=b.getChannelData(0),step=Math.max(1,Math.floor(a.length/160));peaks=Array.from({length:160},(_,i)=>{let p=0;for(let j=i*step;j<Math.min(a.length,(i+1)*step);j+=8)p=Math.max(p,Math.abs(a[j]));return Math.max(4,Math.round(p*100))})}catch{}return {name:f.name.replace(/\.[^.]+$/,""),url:URL.createObjectURL(f),duration:0,peaks}}));setLibrary(old=>old.concat(made));if(made[0])load(target,made[0])};
 const toggle=async(id:ID)=>{await connect(id);const el=audio.current[id];if(!el)return;if(el.paused){await el.play();setDeck(id,{playing:true})}else{el.pause();setDeck(id,{playing:false})}};
 const jogState=useRef<Partial<Record<ID,{x:number,time:number}>>>({});
 const jogStart=(id:ID,e:React.PointerEvent<HTMLDivElement>)=>{const el=audio.current[id];if(!el||!Number.isFinite(el.duration))return;jogState.current[id]={x:e.clientX,time:el.currentTime};e.currentTarget.setPointerCapture(e.pointerId);};
 const jogMove=(id:ID,e:React.PointerEvent<HTMLDivElement>)=>{const start=jogState.current[id],el=audio.current[id];if(!start||!el)return;const delta=e.clientX-start.x;const next=Math.max(0,Math.min(el.duration,start.time+delta*.035));el.currentTime=next;if(!el.paused)el.playbackRate=Math.max(.5,Math.min(2,1+delta*.012));setDeck(id,{position:next});};
 const jogEnd=(id:ID)=>{delete jogState.current[id];const el=audio.current[id];if(el)el.playbackRate=1;};
 const deck=(id:ID,small=false)=>{const d=decks.find(x=>x.id===id)!;const color=id==="A"||id==="C"?"cyan":"red";return <section className={"deck "+color+(small?" compact":"")} key={id}>
  <div className="deck-head"><div className="deck-id"><b className="letter">{id}</b><div><strong>DECK {id}</strong><small>LOCAL PLAYER</small></div></div><button className="icon-btn" onClick={()=>document.getElementById("file-"+id)?.click()} title="Load track"><FolderOpen size={15}/></button><input id={"file-"+id} hidden type="file" accept="audio/*,.flac" onChange={e=>e.target.files&&add(e.target.files,id)}/></div>
  <div className="track-name"><b>{d.track?.name||"Load a track to begin"}</b><span>{d.track?"LOCAL AUDIO":"NO TRACK LOADED"}</span></div>
  <div className="deck-display"><div className="jogwheel" onPointerDown={e=>jogStart(id,e)} onPointerMove={e=>jogMove(id,e)} onPointerUp={()=>jogEnd(id)} onPointerCancel={()=>jogEnd(id)} title="Drag platter to seek and temporarily change playback speed"><div><span>RISALFM</span><b>{id}</b></div></div><div className="wave-column"><div className="wave">{(d.track?.peaks||Array.from({length:100},(_,i)=>10+(i*29)%65)).map((p,i)=><i key={i} style={{height:p+"%"}}/>)}</div>
  <div className="times"><span>{time(d.position)}</span><span>{time(d.track?.duration||0)}</span></div>
  <input className="seek" type="range" min="0" max={Math.max(1,d.track?.duration||1)} value={Math.min(d.position,d.track?.duration||0)} onChange={e=>{const v=Number(e.target.value);if(audio.current[id])audio.current[id]!.currentTime=v;setDeck(id,{position:v})}}/></div></div>
  <div className="transport"><button className="play" disabled={!d.track} onClick={()=>toggle(id)}>{d.playing?<Pause size={18}/>:<Play size={18}/>}</button><b>{d.track?"PLAYING DECK":"STANDBY"}</b><span>120.0 BPM</span></div>
  <div className="eq">{(["low","mid","high"] as const).map(k=><label key={k}>{k.toUpperCase()}<input type="range" min="-24" max="12" value={d[k]} onChange={e=>setDeck(id,{[k]:Number(e.target.value)})}/><small>{d[k]} dB</small></label>)}<label>LEVEL<input type="range" min="0" max="100" value={d.volume} onChange={e=>setDeck(id,{volume:Number(e.target.value)})}/><small>{d.volume}%</small></label></div>
  <audio ref={el=>{audio.current[id]=el}} onLoadedMetadata={e=>{const duration=e.currentTarget.duration;if(d.track){setDeck(id,{track:{...d.track,duration}});setLibrary(old=>old.map(t=>t.url===d.track!.url?{...t,duration}:t))}}} onTimeUpdate={e=>setDeck(id,{position:e.currentTarget.currentTime})} onEnded={()=>setDeck(id,{playing:false})}/>
 </section>};
 return <main className="app">
  <header><div className="brand"><div className="brand-icon"><AudioLines/></div><div><b>RISALFM <em>STUDIO</em></b><small>YOUR MUSIC. YOUR MIX. YOUR STUDIO.</small></div></div><div className="header-status"><i/> DESKTOP MIXING WORKSPACE <span>BUILD 2.0 · CLEAN REBUILD</span></div><div className="header-actions"><button disabled title="Broadcast is not implemented yet"><Radio size={14}/> BROADCAST <small>UNAVAILABLE</small></button><button disabled title="Master recording is not implemented yet"><Mic2 size={14}/> RECORD <small>UNAVAILABLE</small></button><button className="settings" disabled title="Settings pages are not implemented yet"><Settings2 size={15}/> SETTINGS</button></div></header>
  <nav><div>{["BROWSER","SAMPLER","EFFECTS","STEMS"].map(x=><button className={tab===x?"active":""} key={x} disabled={x!=="BROWSER"} onClick={()=>setTab(x)}>{x}</button>)}</div><span className={ready?"ready":""}><i/>{ready?"AUDIO ENGINE READY":"AUDIO ENGINE STANDBY"}</span></nav>
  <div className="workspace"><div className="main-decks">{deck("A")}{deck("B")}</div>
   <section className="mixer"><b><SlidersHorizontal size={15}/> MASTER MIXER</b><label>MASTER <Volume2 size={14}/><input type="range" min="0" max="100" value={master} onChange={e=>setMaster(Number(e.target.value))}/><strong>{master}%</strong></label><label className="cross">A / C<input type="range" min="0" max="100" value={cross} onChange={e=>setCross(Number(e.target.value))}/>B / D</label><small>Crossfader, deck level and 3-band EQ affect live audio output.</small></section>
   <div className="mini-decks">{deck("C",true)}{deck("D",true)}</div>
   <section className="browser"><div className="browser-head"><b><Library size={16}/> MUSIC LIBRARY <small>{library.length} TRACKS</small></b><div className="browser-tools"><div><Search size={14}/><input placeholder="Search tracks..." value={query} onChange={e=>setQuery(e.target.value)}/></div><button onClick={()=>document.getElementById("library-files")?.click()}><Plus size={14}/> ADD MUSIC</button><input id="library-files" hidden type="file" multiple accept="audio/*,.flac" onChange={e=>e.target.files&&add(e.target.files)}/></div></div>
    <div className="table-head"><span>#</span><span>TITLE</span><span>TYPE</span><span>LENGTH</span><span>LOAD TO</span></div>
    {visible.length?visible.map((t,i)=><div className="track-row" key={t.url}><span>{String(i+1).padStart(2,"0")}</span><b>{t.name}</b><span>LOCAL AUDIO FILE</span><span>{time(t.duration)}</span><div>{ids.map(id=><button key={id} onClick={()=>load(id,t)}>{id}</button>)}</div></div>):<div className="empty"><Library size={27}/><b>Your music library is empty</b><span>Add audio files to build your collection and load them onto any deck.</span><button onClick={()=>document.getElementById("library-files")?.click()}><FolderOpen size={14}/> BROWSE MUSIC</button></div>}
   </section>
  </div><footer><span><Activity size={13}/> WEB AUDIO · LOCAL FILE PLAYBACK</span><span>RISALFM STUDIO © 2026</span><span>HARDWARE ROUTING · MIDI · CUE/PFL NOT YET IMPLEMENTED</span></footer>
 </main>;
}
createRoot(document.getElementById("root")!).render(<App/>);
