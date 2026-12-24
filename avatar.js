(() => {
  const $ = id => document.getElementById(id);
  const fields = ["avatarSkin","avatarHair","avatarHairColor","avatarOutfit","avatarMood"];
  const choices = {
    avatarSkin:["#f5d0ad","#d99a6c","#a96843","#70432f","#f0c7a4"],
    avatarHair:["curls","short","long","buzz","braids"],
    avatarHairColor:["#211b19","#593b2c","#d5a24a","#a94d38","#342d52"],
    avatarOutfit:["#f47b35","#282a35","#6a8f86","#8068a8","#e0b94f"],
    avatarMood:["smile","cool","happy"]
  };
  function draw(){
    const skin=$("avatarSkin").value, hair=$("avatarHairColor").value, outfit=$("avatarOutfit").value, style=$("avatarHair").value, mood=$("avatarMood").value;
    let hairShape="";
    if(style==="curls") hairShape='<path d="M31 46Q22 20 43 17Q51 5 67 15Q88 9 94 31Q103 42 92 53L83 39Q63 30 43 42L36 55Z" fill="'+hair+'"/>';
    if(style==="short") hairShape='<path d="M31 47Q26 17 57 15Q91 14 94 45L83 39Q58 31 42 44Z" fill="'+hair+'"/>';
    if(style==="long"||style==="braids") hairShape='<path d="M29 48Q25 14 60 14Q96 15 94 50L91 108 79 108 80 42Q58 32 42 43L40 108 28 108Z" fill="'+hair+'"/>';
    if(style==="buzz") hairShape='<path d="M34 43Q33 19 60 18Q84 18 88 42Q67 30 34 43Z" fill="'+hair+'"/>';
    const mouth=mood==="cool"?'<path d="M49 69H73" stroke="#39251f" stroke-width="3" stroke-linecap="round"/>':mood==="happy"?'<path d="M47 66Q60 85 76 66" fill="#fff" stroke="#39251f" stroke-width="3"/>':'<path d="M50 68Q61 79 73 68" fill="none" stroke="#39251f" stroke-width="3" stroke-linecap="round"/>';
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 140"><ellipse cx="60" cy="132" rx="38" ry="6" fill="#000" opacity=".08"/><path d="M17 140Q19 100 60 99Q101 100 103 140" fill="'+outfit+'"/><path d="M35 52Q35 25 60 25Q85 25 85 52L82 75Q77 96 60 97Q43 96 38 75Z" fill="'+skin+'"/>'+hairShape+'<ellipse cx="47" cy="57" rx="3" ry="4" fill="#30211d"/><ellipse cx="73" cy="57" rx="3" ry="4" fill="#30211d"/>'+mouth+'</svg>';
  }
  function preview(){ $("avatarPreview").innerHTML=draw(); }
  function apply(url){
    const me=$("myAvatar"); me.innerHTML='<img alt="Your avatar" src="'+url+'">';
    document.querySelectorAll(".avatar").forEach(el=>{ if(el.id!=="myAvatar" && el.textContent.trim().toLowerCase()===String(state.profile?.display_name||"").slice(0,1).toLowerCase()) el.innerHTML='<img alt="" src="'+url+'">'; });
  }
  function open(){
    const saved=JSON.parse(localStorage.getItem("yapchat-avatar-"+state.user.id)||"{}");
    fields.forEach(id=>{if(saved[id])$(id).value=saved[id]});
    preview(); $("avatarModal").showModal();
  }
  async function save(){
    const opts={}; fields.forEach(id=>opts[id]=$(id).value);
    const url="data:image/svg+xml;charset=UTF-8,"+encodeURIComponent(draw());
    $("saveAvatar").disabled=true;
    try{
      const {data,error}=await state.supabase.from("yapchat_profiles").update({avatar_url:url}).eq("id",state.user.id).select().single();
      if(error) throw error;
      state.profile=data; localStorage.setItem("yapchat-avatar-"+state.user.id,JSON.stringify(opts)); apply(url); $("avatarModal").close();
      if(typeof toast==="function")toast("Avatar saved.");
    }catch(e){if(typeof toast==="function")toast(e.message||"Could not save avatar.");}
    finally{$("saveAvatar").disabled=false;}
  }
  document.addEventListener("DOMContentLoaded",()=>{
    $("editAvatarBtn").addEventListener("click",open);
    $("closeAvatar").addEventListener("click",()=>$("avatarModal").close());
    $("saveAvatar").addEventListener("click",save);
    $("randomAvatar").addEventListener("click",()=>{fields.forEach(id=>{const el=$(id);el.selectedIndex=Math.floor(Math.random()*el.options.length)});preview()});
    fields.forEach(id=>$(id).addEventListener("change",preview));
  });
})();