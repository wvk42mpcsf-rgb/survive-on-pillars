local BotAvatars = (function()
-- BotAvatars (Tab, v63, Oct 10 2026): every bot gets a different, human-looking avatar, new each round.
-- Source: real players' avatars, read at runtime with Players:GetHumanoidDescriptionFromUserId from a pool of ~2,000
-- public, active accounts. Each bot MIXES three of them (outfit from one, hair/hats from another, skin tone from a
-- third), so no bot is an exact copy of anyone. Body-part bundles are dropped and sizes are kept normal, so they look
-- like ordinary players. R15 (layered clothing works). If Roblox's avatar service is slow, a curated fallback is used.
local Players = game:GetService("Players")
local BotAvatars = {}

local ID_POOL = "6jdu4,7esxo,17ccup,1i2w93,1rz34z,1z9rl0,2gyi0d,2kedr1,2kke0h,2me9rv,2o67ch,34yf12,49v6mf,4x72m6,599ahd,5nur2t,5whyik,7e8a4c,7kgarm,7x1mmc,80y94h,811fd9,8l3qek,8l5djk,8l85hv,8yyqcw,98rsbl,9gxlkn,9suqvp,a0uayn,aae77n,ao49n2,awuc19,ayqozm,b27891,barvde,beowz3,c19qxl,c1h3zz,c2nkr6,cs5cd4,domso0,dpi4fy,dsg2vc,dvkh3s,dwozwm,e5vvkw,ezuyxa,fg5t6g,fsvx2m,fxmq8q,gkgsrw,gyuax8,gzln7m,ii4f1c,iicy80,iv07ym,izhn1i,j9lpkg,jdt8zp,kea3vu,l8qguo,l9wm00,lg49ew,liizbl,lwj85h,mdtalf,mipzbn,mk47yr,mr6zt2,muwwqj,n56vou,naz55t,nwzrub,o4odse,o6tpsf,o7ovhc,od8p32,oiq52u,omw5uy,oon22c,opdn1g,ovnq33,p6qdve,p7ljxt,paydye,pht02l,pikq5a,pji027,pxnob8,q1iajm,q1ws3s,q5svwm,q9bhc6,qchqjy,qd3pyb,qlvguc,qzlso1,r5nzzj,r719pz,r9ner0,rdnmh5,rfmncn,rrtpr6,rtdd83,s06b48,sk6uzz,su133u,svby7l,t14g6g,t1ywm9,t4xwqe,tbebdc,thasc9,thz8ko,tl0iey,u3bdih,ua11yn,ud6u54,ud8pbk,uhyhvi,ujaoxn,umrajn,unqv53,up4n5b,ur4jon,uwerb0,v153qq,v6r3wu,v87gyt,v9quo2,vqvaly,vuqbzk,vwvtex,w0xcwb,w6tek2,w78kzo,w88uxn,wb3fc0,wce5gr,wdq95p,wi82kr,wxeddk,wz0ohx,xashdl,xcxu9w,xoqadv,xsycxt,y2r5fw,y30rkz,y48yhy,y4kg7x,y5vlyn,10fauji,10imv01,10iw13m,10m6rl7,10xrvl0,111m2qo,113dxp9,115u49z,1171pzb,117h511,117k4d1,11gago1,11nszkg,11qwk7a,11wir14,11x2sre,1297ba1,12a17nj,12cgrkk,12elzdb,12g8s7k,12kk9dk,12tozdb,12y46n1,12ya7wu,1327dun,132tvh8,137pypy,13868xz,138pbzu,13ebvpg,13j330k,13rh0mb,13veu1i,140n0rl,141qlhq,146tiwl,14eoknz,14et8zm,14ghtfr,14gyxgv,14naqdj,14ql1ae,14rgob4,14vm9xh,1586y6d,15q9dnm,15wl7kl,160vvub,16d6ut6,16i3b10,16n26fg,16p04cq,16px8n2,16rct4q,16zhz7v,179eyvz,17efid5,17gccke,17hfcp1,17ncxox,17zuxbs,181ieuf,182aehk,18e0934,18iwln7,18jq31z,18uizkn,19b7v4a,19cmx0g,19ombfe,19ydp6t,1a37tm2,1a6fmnf,1a84hth,1acdnxy,1adwrxf,1aovhgw,1ap5lhq,1bal4j8,1bj7f7x,1bou1jv,1buimf6,1c25gmv,1c80cj3,1cg1893,1clrul3,1cpaeup,1djxkhh,1dx98wo,1dxizxn,1dylaqv,1dzkvrf,1e7m8e8,1e894tq,1eak4ic,1ebawxr,1eh79nl,1ekdsu6,1ekfy4o,1et36zo,1eutesy,1ezdkta,1ezlyp1,1f68p8e,1f6xasr,1fazqqp,1fe0gzg,1fkfxlx,1fmor81,1fmx9f2,1fr415v,1fzki70,1g85or3,1g8sdiw,1g98oan,1ghtptw,1giay24,1gmq54g,1guy98k,1h6k28s,1h94jyr,1hibogg,1hn5xde,1hsuxuj,1hx1ze6,1hy3s60,1hyxbsg,1i22qps,1i98cnx,1iepsjl,1ierajs,1ijma17,1ipybi0,1itxgnn,1iw0eqs,1j0imws,1j2casc,1j6tsm2,1jagr2k,1je4q25,1jg4agu,1jy4jvm,1jze36l,1k4yoi1,1k8ft9a,1kg0rm2,1krq26n,1kxlv23,1kxy80c,1kyaklx,1l50106,1lcldo8,1lnb9ts,1lpu8ck,1lqn9hd,1ltfo53,1ltlogi,1m2bht0,1m2qn4y,1m9dxsp,1mea9fj,1mhj8ul,1mmyzyi,1mn6fib,1mp5r5s,1mq1efd,1mq2f9u,1mq4if9,1mr0v3q,1mugzk7,1mwdnro,1n02ti9,1n3bsyx,1n79z5q,1nczudg,1nfg73o,1o84qxa,1o9joj6,1odt4t5,1on511w,1onfjav,1ooqkjv,1ot15d3,1ovom87,1ozqeqs,1p2r2au,1plhemp,1pne2n7,1ppnn1e,1ptskt9,1pvsw2i,1q0vnvf,1q74n8u,1q82zl1,1qspda2,1qxolgh,1r0sc52,1r413ux,1r4rl0l,1r7s3p8,1rcfrxv,1rerlov,1rhmwwp,1rhwn2j,1rlxb3v,1rngffg,1rohr42,1rousxl,1rpj2jk,1rpxjmf,1rs348e,1ryiy4n,1s7jo2p,1sbsru6,1shrab6,1sjptjt,1sl5yex,1ssz247,1sxf5u1,1t3lmhe,1t792th,1tbmsdf,1td4p3a,1trhu49,1ts2npt,1tuaq8m,1tys5p3,1u900c1,1u9d16y,1ucoibc,1ugjkv9,1urnim8,1vmqs1l,1wco3g4,1wg60sv,1wgosvr,1wnhvul,1wz5uq9,1wz86w4,1x2wkyc,1xagdj0,1xletlu,1xp6nfu,1xqo23x,1xvuojb,1y1h8qg,1y5tisz,1y5w6yk,1y5xak6,1y92m5m,1ybf64h,1yd5197,1ydl6iy,1yxn26c,1z87vy1,1zbtqii,1zj38yw,1zk3pto,1zmo2g5,1zny5l6,1zoi637,1zqtbjh,1zzxubq,206fzjb,2092hqa,20amtgw,20g7i39,20jd79c,20ml57k,20q6zbw,210ip9o,21gabez,21iehd8,21kq3h6,21rcurc,21sp7vz,220e0vb,2229a0k,225tjnk,228c72t,22ebx71,22pj3zk,22pr6bq,22w6vsi,234jy25,236mkng,23g2l2n,23izy68,23wzlc8,23yz99p,23zou6j,246lhbt,24aq9v8,24bm6m3,24h830y,24qp33h,24r1vl6,24ubuff,24wmr0b,258r856,25etncf,25fddv5,25inl81,25ioz8b,25m8hzw,25o3cs5,25rq0ni,25vrpzj,25wssg0,2601fyn,26agegn,26e0hwx,26kv1zi,26ob0mm,26w9jsl,26x7438,26xavjb,26y811t,26z5i3w,276rxur,2780pnz,27ahypc,27dmor0,27lcksl,27n1uzo,27tjakm,27wmn8d,27xb7v2,287f6qc,28a7hoc,28c6ffg,28der8j,28ic8rk,28pzhqg,292px5f,29a9qxf,29al4hc,29axaug,29bh8xf,29ea5e7,29eh2dp,29gtzpf,29hjz4i,29keh1o,29qbg3w,29s6xor,29vvkip,29z9iz3,2a4f05e,2acbqmr,2adf853,2adx492,2agqnix,2ajmk59,2almixp,2anffn9,2aq43n1,2arlmvu,2au5lr7,2axw28r,2ayi32g,2az4l9c,2b2bepv,2b4gkx9,2b6zo70,2bczlbt,2bdkhct,2bglriv,2bhpvp4,2bi1vsr,2biaf0c,2bmjwzt,2bot0zj,2br97pj,2btzy68,2bvbjof,2by3x9i,2c0pwm3,2cct3bv,2cdokb7,2cgz6mf,2ciz8m4,2cmnq2v,2cmsn6x,2czn7do,2daxpb0,2deg6pp,2dhubtq,2dq4yjw,2dqrffo,2dxl84s,2e2toq9,2eaq0us,2ebej0x,2ebewp2,2ebqvwu,2eewl4f,2efxftw,2efyeji,2epbybo,2epsuv1,2eu5eov,2ewmo3f,2ezhx60,2f3mbz7,2f6iaii,2fa18m8,2fgxei9,2fnnn96,2fo1joq,2fv6xeg,2fyonkn,2g754w9,2g7jb55,2g8w4ig,2gavisx,2gegq2p,2ggecj6,2gk7jxz,2gmdadc,2gqs1xy,2gulc86,2gyybfq,2h4030p,2h4u8mv,2h5ng57,2ha4bzh,2hbw6im,2hc3w98,2hdie2g,2hi9zei,2hj4u2r,2hkhbkj,2hmg53b,2hn3xte,2hrz19d,2hw59yz,2hybch0,2hyc39x,2i0xp04,2idf7xm,2ieisx0,2iew4sz,2if06vc,2ifr3xq,2ii0ev2,2infowp,2ipt4zv,2iv3fqa,2iw998o,2j4ekch,2j98bg0,2j9cgph,2jk602s,2jnmaj5,2jo960k,2jswlko,2juknth,2k1k2i9,2k1lljy,2k365n5,2kbpp4n,2kc08it,2kn18ts,2kquc24,2kx50j9,2kzloyw,2l1w9oq,2l700o0,2l71xr1,2le7nbx,2lendzo,2lobt2u,2lrpd6r,2lu2gl4,2lxhrmc,2lxxq2j,2m81xsj,2m9k6q4,2mbc9bj,2mbnshu,2mbwpek,2mbztc4,2mnfjqx,2mqmxks,2mu3i29,2mufdjk,2mwd73o,2mxvawo,2mxy8yo,2n0roiq,2n5xqou,2n7fp7o,2n863x5,2ni0wwu,2nktx0w,2nmwg6q,2nmzpou,2nrpvyx,2nzdk4u,2o722jy,2odaxkn,2oq6w6t,2otsjtk,2rh57a9,2rqsnq4,2rvdgxf,2rywclu,2s4r6us,2s55zzs,2sipgxd,2so1gd2,2sud7ki,2szewgk,2t2f702,2t6thw8,2tclzl3,2thogwu,2tkecew,2tki14q,2tpiz6k,2tuayqz,2u5neeg,2u6emn4,2ufavtf,2uh9dj7,2uiwece,2uk4at6,2ukvztn,2uniob8,2uoqa4d,2uwfjg9,2uydh97,2uz5pqf,2uzqbpd,37s4zaw,37tfynn,384yqca,388ghwz,38cvz2c,38f0x0z,38p1v4r,38vyh30,391yym7,39749u5,398uvdb,39azcmt,39bugie,39g3nkx,39ryf9a,39wvti2,3a4iy35,3a4kpe0,3adcg52,3apjeao,3b1yblk,3b2s61d,3b7jv2t,3beb5y2,3bfsxhg,3bn7evu,3bnvh0l,3bolhuf,3btfqgt,3bwhogx,3bznmim,3c4bzzv,3c4ohbn,3cauhum,3ccf1vu,3cgoxf2,3ckw01h,3cpwb86,3cz2zp0,3d5mouo,3dbfw44,3dblh0u,3ddtiz6,3dnocvf,3dqdzrs,3dvz4iz,3dxds2r,3e0l5ox,3e90ns8,3ebyr8d,3ej7aeu,3ektt1g,3enns4l,3enrevy,3enrin0,3eofkvu,3eqxkvg,3f4zspx,3fc5yjn,3fcqfc6,3ffx6xc,3fkwz5t,3fmvplu,3foa5yd,3ft8bb4,3fy0czn,3fygj9r,3fyq1vd,3g4f6x1,3g9f9uv,3gbt2lm,3gohq6e,3gpeqwj,3gweu9l,3gzgc2q,3h14nko,3h8f0rx,3hag1g5,3hag9b0,3hgad6u,3hh31b7,3hj45rv,3hjg2tk,3hqdohi,3hqtqad,3hv72c1,3hy35vn,3i38aaz,3i4srys,3i51k4m,3i56ole,3i5ao6f,3i5otmr,3igfpjx,3itibk2,3ivdd67,3jaupz5,3jbiede,3jgr007,3jovzae,3jrpdc8,3js7da6,3juehpo,3jv0ume,3jwbzdy,3jwq6ef,3k4feln,3k4w8xj,3k5i3es,3k8knq3,3k979sx,3ka68i1,3kdsjhg,3ki70b7,3kid3ri,3kkcpwn,3kl6j1v,3kngjem,3kpqhb7,3kxnaim,3kyggut,3l1ysna,3l2l5zk,3l4qnom,3l5xe56,3l8pju6,3l9dpi6,3lb5h8n,3lbllpd,3ldggec,3lg1vpe,3lg6ggt,3lx6cuf,3m3xvoe,3m9w4l2,3maw8ny,3mbky26,3mgp6mi,3mluche,3mmfp34,3mnnygh,3msqeqe,3mu6uel,3mub9to,3mwd2e1,3mwo5hg,3myba1a,3myv11h,3n3e0tu,3n6rguz,3na9hpc,3nczh9s,3necj3f,3nk0uns,3nl5mw3,3noull9,3nqxy3w,3nrt56e,3nwo268,3o20k7k,3o2ek9c,3o3pvrw,3o4cwwn,3o6hjef,3ob0p9t,3ofi8rl,3oizh57,3ol9k70,3ol9kps,3om2r2o,3om9kel,3os8nm4,3ot05xw,3oycfe0,3p3f7et,3p3onl3,3p5xkdj,3p9ysqe,3paf6a8,3pf0put,3pj0yoe,3pnamud,3pnxf9w,3ppo4bj,3pr1l25,3ptpz7l,3ptvwp1,3pujymz,3pvkl5o,3q2yc3q,3q64szb,3q748mi,3qin69i,3qlo7u9,3qtw8xd,3qxkies,3r0puue,3r1mn4g,3r29mdn,3r5r02n,3r7sa5o,3r8m2ay,3rbgxuu,3rcxots,3rf36rm,3rghz47,3rrgnwm,3rtl4lj,3sb64vn,3sen6hz,3shfc6k,3sjko7w,3sk1cwb,3sm8z98,3smdi3n,3sp2kld,3sru3e3,3sxsbqk,3szg7wm,3t07mlx,3t73pkc,3ta1ybt,3tcfrab,3tkgppb,3tm8e1w,3tnyprc,3tqpsl0,3trgb6w,3trqmni,3tv5trt,3tvzjdw,3tz7cra,3u0hz9z,3u2wewr,3u81sx1,3uairtk,3ub9b8m,3uddu2d,3ughqgk,3uxsq8p,3v0efsd,3v694km,3v9fymh,3vdbh2l,3vds1w8,3vgmj6y,3vmwm4c,3vuizsw,3vwj1mf,3w05fxq,3w2z994,3w4esny,3w5n4su,3wajfw8,3wcckg2,3wec06u,3wjbfxb,3wl63ay,3wo0vst,3wt7gt3,3wyj2qd,3wyq3j9,3wz7rxi,3xb87vf,3xfupho,3xggtct,3xi8vgq,3xna4jj,3xsc3w8,3xzykkc,3y00hyz,3y0y9u3,3yfmedq,3yfud75,3yonrjh,3yputna,3yti45e,3z237mi,3zdi9dy,3zjotww,3zna0nu,3zpbvh9,3zso5uk,3zsyjk6,3zult5n,403xl1j,404yxib,4051vax,40991kk,409noi1,40et01k,40fqxu9,40j65on,40osme8,40qhlfr,4102wyw,410szfu,4116yff,4125s2s,416iv1s,41k277f,41kh8g8,41lrpw6,41qlpt5,41sxr45,41yrczy,41zom7k,4221lne,428f6fk,429kb7n,42d66n6,42frc71,42g5f34,42j557o,42os9az,42txddf,42vbhx8,434ir31,43e524u,43hl0fi,43mgaeg,43n4uta,43nmmxz,43oag1z,43ocudp,43p4qv1,43pbv01,43um3gd,43v0a96,442f4z4,446o4bf,4480e0l,448h427,44jinh9,44ms3cr,44nwmd4,44tla6p,44x3ktv,451cnpr,453p881,454gb3d,457gcbk,45a1srv,45fd5s8,45g2s10,45gz0h1,45i7bz3,45lh6in,45p4b5v,45ubt6g,45uu9ll,45wpji4,45x7ay6,45yqejh,465eh67,46b1v0r,46cgyd1,46g3776,46morr7,46neh4j,46ppqyn,46psvb0,46sdccn,46v2tw6,46vi44h,46zi8rw,4713547,47ah7wr,47bn7yv,47m3b9w,47ojnn3,47ol8y3,47tczsd,47vq522,47zqhps,484r10l,4861wu5,4884s6n,488st2a,48bktl5,48d1ywp,48f6jms,48hlwyn,48j03te,48k5rr3,48k7qqu,48nxt7z,48qyu7b,48tzvjh,48uo8bp,49bax88,49hs025,49lfc47,49ls50o,4a1mwro,4arwef5,4ativwr,4av1jgw,4b6v9dw,4b9kyk3,4b9mpu9,4bbmrc8,4brq3r1,4but0eq,4c042d6,4c0z878,4c3s4on,4c7c3be,4cesmv1,4cj79of,4cotlzd,4cpy45l,4cq6u9b,4cscxkq,4cxgq48,4d1ctiu,4d3r9bm,4d5t5tl,4dav7pt,4db9a2z,4dhht6p,4di8mln,4dmf081,4dt3sec,4dvrgy9,4dwmve9,4e4g2q6,4e5x6ra,4e8f0bh,4eaib6v,4ecz9f2,4ek9esq,4el08o4,4eq5j17,4es7r0n,4esgf0t,4etaimg,4ewfxsg,4f03u63,4f8esty,4fclxze,4fgx2qm,4fjmr5v,4fn36ot,4fyc17w,4g4xwfm,4g6tvkq,4gbwphe,4gl4jro,4gz075w,4h02vwi,4h3lecd,4h3qtnx,4hbfhf6,4hbs0xt,4hcisc0,4hmglhv,4hnozfz,4hrc6bg,4hzjcn5,4i19xan,4i2mz01,4i3pdkq,4i5uklu,4ic6jqk,4iitd7k,4ike9fb,4ios56p,4ip90q4,4isr17m,4iw0n6t,4j4m503,4j60s85,4je8ci1,4jebfts,4jil4n2,4jpjanx,4jrsw63,4jylswz,4k3yej5,4kh2zml,4ki8txb,4kl1r8o,4ktjlth,4kvqylm,4l3sstj,4ldw5bk,4lem4qn,4liqz8p,4lj0iyc,4lj0pf0,4lpsq6l,4lt5ugx,4lv7yfr,4lywndp,4lzb8zm,4m1z5nb,4m2f65l,4m51y5e,4m957p5,4mbad1v,4mcl6o7,4mtbev7,4mvpi6e,4myb1bo,4n0fbeq,4n4j1sd,4n7hunt,4nd2jwl,4nd5ez3,4nsc3pm,4nxr9sp,4nxwria,4o0u6sz,4o8t6rb,4o9aypc,4o9bld8,4ofjual,4okvmol,4omhmo9,4opq8ev,4orjuwn,4osufz3,4osz2ts,4ot9c1m,4p0pyt0,4p1ml8x,4p4afvm,4p56imw,4p6tmsm,4p9u3l5,4pfhdfg,4pgs5k6,4plqpg8,4pmgpcw,4pot3zi,4pqvx1d,4pqyxam,4pzjp5z,4q0dqqs,4q9velf,4qdqx51,4qpwelc,4qqcn7t,4qr1rd1,4qt809h,4r8zcgg,4r9d7zo,4rcj7te,4rd7lle,4redsgh,4rjfagk,4rmpa20,4rpzv50,4rqlifg,4rr8rps,4rwc35n,4s2c81d,4s51ysy,4s9yb8u,4sawxsh,4shrk8c,4sj3ezl,4sjtad3,4sm26ki,4spmbvk,4swwakw,4sx1azv,4sxocrv,4t0rmy7,4t835rp,4taqlbq,4taykpe,4tb1cs1,4tcir7z,4tffgtj,4tlax93,4tquela,4u054g6,4u65q55,4ufpmvv,4ujvhq4,4uqq003,4uvc27p,4uzi5in,4v3zly4,4v4ej77,4v7h6wj,4v85mfq,4v8qqg8,4v950lf,4ve0m2n,4vgsbhq,4vidmxk,4vmfumj,4vnuo6z,4vr1v50,4vvq002,4vywdy7,4vyyc5t,4w0denc,4w58r2c,4wb0nou,4wcl6e9,4wd1p3t,4we2uer,4wfvkk9,4wkpikc,4wlgojd,4wnok8e,4wpbd85,4wupvxr,4wv3f2x,4wwh6ye,4wxwd4b,4x109cx,4x3f9qx,4x3ob4b,4xfw8ow,4xh9uwu,4xiupp5,4xlfs8f,4xndlg0,4xnra11,4xo18p3,4xpor4z,4xqqfq7,4xrvl32,4xs97oy,4xu8u0x,4xvfner,4xvqy78,4xwnt7j,4xwzd2t,4xzek5b,4xzptp8,4y4grkz,4y6mv0e,4y9wynm,4yb93ny,4ygkkzj,4yi4s6z,4yl671v,4ynhfsx,4yp7gvw,4yz9hiw,4yzeyhr,4z10wx3,4z22n9q,4z8n9np,4z8s7lm,4zbh4cv,4zekqwx,4zgrqyf,4zgrswa,4zjl0ar,4znooyz,4znt3c1,4zsuk43,4zsww8n,4zy68og,4zyn05h,50079nn,502uvmd,505aax3,5069d7s,508pnbf,509o1gg,50a1twh,50b6mos,50dp1qd,50gcoag,50j6vdq,50jtoyg,50mbkkf,50nc4f9,50neu9i,50q7tby,50rnbji,50sm17r,50wavvu,50wmo1q,512175z,517ydmq,518v033,519t7vv,51cy2z9,51gyj97,51hy3s7,51iirsf,51krvq4,51kwucv,51luvkq,51lvccr,51n5lpk,51ofn1w,51ofr8f,51pv9z6,51qj012,51sjbbt,51wnfis,51xhdyo,522z4lc,5267x1s,526wsmc,5294521,52dk4vh,52io02r,52isrx0,52jc5jf,52k2yyc,52lgj7z,52mo82h,52nznzl,52ocypg,52odwhi,52oyezj,52p9lko,52svy0n,52w3or6,52xc8c2,52zb88m,530rc3p,531nw7b,532f6b1,5339hwn,536abnw,536ak5y,536ak7x,536elfw,536elgl,536f5wp,536f5zg,536hcbb,536hcc4,536hqp2,536hqtr,536i6r2,536i6rl,536iaxd,536ic7s,536icjy,536idqw,536if4z,536ifwz,536ig8f,536ig99,536iilz,536iiwe,536ikfx,536il66,53aeinu,53c6vbs,53f1d6b,53fx0ks,53ksbzp,53mxjf6,53q5mgk,53s337b,53t6mku,53tepil,53tzq33,53uw5wo,53xgiri,53ysebw,541ljyy,5429yzt,5438lei,543pn3c,547q25q,54f6phe,54f6vy3,54f71a2,54gqlx7,54h92vv,54i4w6x,54jjzly,54kppqs,54msmcw,54ny9wg,54r08xb,54rtjle,54snpi8,54tc2st,54u2lg7,54ucp0f,54v63zg,54w7ic3,54y4d04,54yypjl,5511vsq,553x29f,553x2lo,553x3qx,553x4ts,553x7gq,553xbnj,553xdj0,553xdj1,55904b3,55977df,55bcvqq,55c78c7,55dimk4,55dt7nl,55fei6u,55hbmb1,55hqiqn,55i1arl,55npu2p,55qhtgv,55s2989,55s63l1,55s65up,55s65uu,55s66zt,55s67r9,55s68h6,55s69mf,55s6a07,55s6a0a,55s6a0k,55s6ar8,55s6arb,55s6arc,55s6bwq,55s6d0i,55s6dsc,55s6dsg,55s6fbd,55s6fop,55s6h70,55s6hjw,55s6j30,55s6ju6,55s6jub,55s6juc,55s6jue,55s6k85,55s6km8,55s6lrz,55s6mjb,55s6ofh,55s7w7v,55t2ynm,55tipaj,55tmpyo,55v6pl0,55vgkii,55vkn9b,55wjlok,55x9cs9,55xajpz,55z9kke,55zzoxd,560newc,564etcy,56694z9,566eots,566k1fo,56c6lgo,56daxho,56e6kwj,56ekviu,56fud16,56fufnl,56fug0f,56fujgk,56fun8s,56fuqb5,56fuwcr,56h54z3,56hbgyy,56l1lg4,56lz46j,56mwa91,56nonbg,56nqdn1,56nqf3e,56os6b3,56vd8yl,56wavu5,571rjht,572v629,572zu3a,573u8r9,573u9ip,574bf9q,577tz5i,57840q7,578n3w8,579fym6,57a7z36,57alyid,57b68zu,57be3py,57bjdfs,57bkg35,57bkgv8,57bklrc,57bknnh,57bko12,57bp7w8,57c4d03,57cm1cc,57dgui9,57dqlmq,57gmp7d,57gwsjg,57iabfj,57iyi99,57kxssk,57n8ekr,57rxkxd,57soiuz,57t9n1v,57td6wc,57tdflc,57tdhui,57tdll6,57uabew,57vza5c,57wqedw,582jaea,582k9ii,582k9wn,582kaob,582kcit,582kdpb,582kes8,582kesg,582kh1v,582khfk,582khsu,582kilh,584dknl,5860k82,586g2yu,58ag6lx,58ba4r2,58destn,58e95rw,58gqr9j,58hiaow,58hxj9t,58itkms,58j6w4l,58kytmi,58kyvho,58kyx1x,58kyzb2,58kz467,58qhhwp,58r0qw8,58t4lht,58t4mzn,58t4oue,58t4syz,58t4v7n,58t4v7q,58wqca4,58x18cp,58x8bor,58xc5no,58xeusl,58xeusn,58xey57,58xf011,58xf2b8,58xf8qh,58xfmko,58xjt8p,58xy609,59134la,591n8ah,5940me9,596cehl,598r312,59atxiw,59eviw6,59f8the,59f8w2n,59f90ow,59f94sm,59f95yb,59f96op,59gatbo,59j2ned,59nekkg,59nkori,59op413,59ptq7b,59scyct,59sdho2,59sikzv,59silrn,59siqn0,59siv4j,59skdpx,59skfkf,59skfz0,59skgbt,59skh2q,59skh2s,59skh2y,59skht2,59skht5,59skhti,59skikl,59skkvz,59sklz0,59tzyci,5a1euog,5a1nnub,5a1tsib,5a5xdpo,5a6729a,5a6s7tp,5a79bop,5a7l3f6,5a7u989,5aauli5,5aavh72,5ahx5xl,5ak2bqd,5amxjav,5aptsnk,5apwv5y,5aq4643,5aq46vs,5aq48r9,5aq4c99,5ashd5k,5atyqkg,5aua8p6,5av7zwk,5aye8bt,5b1demw,5b29l40,5b5v64c,5b6a9nx,5b88apm,5b88d0x,5b8icai,5bav1l3,5bcuipz,5bdw2va,5bekp92,5beoinm,5beokyp,5beom34,5bepiih,5beplkq,5bf67x3,5bggv5n,5bgusfn,5bh1xsy,5bhb89t,5bib4pe,5binngf,5bj6do3,5bk40is,5blc4o5,5bnfwbf,5bp6dqx,5bqm70k,5bqwq7l,5bryjbf,5brz68g,5brzfpm,5brzls3,5bso45a,5bt51eu,5by66gy,5bycbmq,5byfmx1,5byg1ce,5byg4et,5byg4f0,5byg8in,5bygaui,5bygbmc,5bygdh5,5bygg4i,5bygis3,5bygis5,5byiolm,5byy0ek,5byzyda,5bz2lde,5c14743,5c1g1aw,5c3mqkh,5c3n6av,5c3v9ap,5c3ve4l,5c3xy8k,5c41ufj,5c5pqe1,5c5w3yf,5c5xx16,5c61zrb,5c83mqe,5c983wo,5c9b0oq,5cc6j56,5ccokdm,5ccu7le,5cdav6s,5cdnnps,5cehuuj,5cgaeyw,5cgnsnl,5ci7wl2,5ciq7nl,5ciqs3z,5ciqsib,5ciqtz4,5ciqurt,5ciqwmg,5ciqx09,5ciqxs6,5cir4ex,5cir54x,5cir5im,5cir5xu,5cir7dl,5cjvbrp,5cl5eip,5cl5fz8,5cn06kd,5cn4t9i,5cn5gco,5cnc0aq,5cngsut,5cpf7ay,5cq486w,5cq84hi,5cqmkni,5cr7p5k,5cruow4,5csl682,5ctjfm9,5cwf9g1,5cxoxoa,5cxxh46,5cyqflz,5cz2j96,5czoufe,5d1qkjl,5d2708q,5d2djnd,5d2djnj,5d2dojn,5d2dvq1,5d2e3rr,5d2e5oj,5d2e9ht,5d2e9si,5d2eftd,5d2f1n2,5d2t79v,5d3sp3k,5d4gd1y,5d65pd9,5d6hktt,5d6o439,5d90h50,5d9t71o,5dbmldf,5dbx0lp,5dbxbme,5dbzely,5ddq80b,5dgad4x,5diwwfv,5djau6h,5dlefiw,5dlehs1,5dlewmd,5dlexdm,5dleyis,5dlez9k,5dlez9n,5dlf14y,5dlf5an,5dlf6t9,5dlfalt,5dlfe0y,5dr8vv3,5dsj8pt,5dssein,5dsz70f,5dtavl1,5dutqnc,5dvish2,5dvm9wx,5dvvyxn,5dvx9zx,5dvy982,5dwmhyz,5dwtn43,5dx8cev,5dxdr71,5dxpzfn,5dyglma,5dyhmaw,5dzvl5e,5dzxly6,5e02w0k,5e0c0if,5e0dkls,5e1iegh,5e23ty5,5e29hvf,5e2skwk,5e30zr5,5e32yq7,5e38d18,5e38tsm,5e4d4ip,5e4xe7d,5e4xggq,5e4xicx,5e4xj4k,5e4xj4l,5e4xq8r,5e4xsjz,5e4xsxs,5e4xu34,5e4ypbx,5e5onkp,5e65s8f,5e6u1uu,5e75hwx,5e78kq0,5e79pu7,5e7ou2h,5e8pryh,5e8wjyq,5ea11nu,5ea3j9l,5ebdfip,5ebed94,5ebepdt,5ebeph7,5ebeqaa,5eber52,5ebewey,5ebgfy7,5ecjgx5,5ecl8ce,5ecnb6w,5edht2n,5eeca02,5eekf60,5eew00i,5efmgph,5efs2lr,5eftgo4,5egm7vx,5eh30r9,5ei6ye1,5ej4yr8,5ejys92,5ekll8g,5el28sa,5eldors,5emy3a3,5ennb28,5enndpz,5eonceu,5eonhne,5eono51,5eonplt,5eonpyf,5eonqfc,5eozi72,5ep09ga,5epoxvq,5eqm6uf,5eqo47x,5eqo7ko,5eqoayf,5eqrn6j,5er0rhz,5erfvjc,5eroix3,5eso767,5et78a6,5etffo9,5ethhfn,5ethqbq,5etoigt,5etqjn2,5etrp1c,5etzor0,5eu1vo6,5eu4v0g,5eu7gh9,5eu9y2f,5eudhui,5eunekh,5evddjk,5evzt0r,5ewc6im,5ewhocu,5ewmzqa,5ewory9,5ewr981,5ewuhde,5ex0cd7,5ex0re7,5ex5adq,5ex60it,5excpyb,5exd76a,5exed7x,5expiww,5exuqih,5exy4h9,5exyghe,5exynbm,5ey4vga,5ey5ltb,5ey8kie,5eyd4j5,5eyd60v,5eyh84m,5eykqy1,5eymnnw,5eynhxh,5eyo0ew,5eyolh8,5eyolm0,5eyp6dc,5eypyb3,5eyrwsb,5eyt11v,5eywbj4,5eyxqmg,5ez0qdn,5ez204e,5ez2rbx,5ez54aw,5ez5euj,5ez9336,5eza6h7,5ezb2nv,5ezbne8,5ezcc2h,5ezcm2g,5ezdmn9,5eziaq1,5eziiu9,5ezjrui,5ezmmy3,5ezmp9c,5ezmxxf,5ezopjh,5ezpl21,5ezq23t,5ezsdsl,5ezsjac,5ezt052,5ezu9cf,5ezuvlv,5ezw43i,5ezwa07,5ezx0xd,5ezxdo4,5ezxixl,5ezzjcc,5ezzvum,5f0039x,5f00tsn,5f00z91,5f01253,5f01ohv,5f01sr1,5f023ob,5f02kku,5f02w49,5f02w8b,5f043s5,5f048gu"

local ids = {}
for s in string.gmatch(ID_POOL, "[^,]+") do table.insert(ids, tonumber(s, 36)) end
BotAvatars.POOL_SIZE = #ids

local CACHE_MAX = 36
local cache = {}            -- ready raw descriptions { desc = HumanoidDescription, id = userId }
local usedIds = {}          -- donors already used in this server (no repeats while the pool lasts)
local rng = Random.new()

local function nextId()
	for _ = 1, 50 do
		local id = ids[rng:NextInteger(1, #ids)]
		if not usedIds[id] then usedIds[id] = true return id end
	end
	table.clear(usedIds)
	return ids[rng:NextInteger(1, #ids)]
end

local RIGID = { Hat = true, Hair = true, Face = true, Neck = true, Shoulder = true, Front = true, Back = true, Waist = true }

-- an ordinary-looking donor: wears clothes (classic or layered) and isn't a giant / tiny / stretched avatar
function BotAvatars.isNormal(d)
	if not d then return false end
	local layered = 0
	local ok, acc = pcall(function() return d:GetAccessories(true) end)
	if ok then for _, a in ipairs(acc) do if a.IsLayered then layered += 1 end end end
	local clothed = (d.Shirt ~= 0 or d.GraphicTShirt ~= 0 or layered > 0) and (d.Pants ~= 0 or layered > 0)
	return clothed
end

local function fetchOne()
	local id = nextId()
	local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
	if ok and d and BotAvatars.isNormal(d) then
		table.insert(cache, { desc = d, id = id })
		return true
	end
	return false
end

-- background top-up: a few fetches at a time, never a burst
local filling = false
function BotAvatars.startFiller()
	if filling then return end
	filling = true
	task.spawn(function()
		while true do
			if #cache < CACHE_MAX then fetchOne() task.wait(0.6) else task.wait(5) end
		end
	end)
end

local function take()
	if #cache == 0 then return nil end
	return table.remove(cache, rng:NextInteger(1, #cache)).desc
end

local function clamp(v, a, b) return math.clamp(v, a, b) end

-- build one mixed description from up to three donors
function BotAvatars.mix(a, b, c)
	local d = Instance.new("HumanoidDescription")
	-- outfit (donor a): classic clothes, face, head
	d.Shirt, d.Pants, d.GraphicTShirt, d.Face = a.Shirt, a.Pants, a.GraphicTShirt, a.Face
	d.Head = a.Head
	-- accessories: layered clothing + small rigid bits from a; hair + hats from b (when there is one)
	local list = {}
	local okA, accA = pcall(function() return a:GetAccessories(true) end)
	local hb = b or a
	local okB, accB = pcall(function() return hb:GetAccessories(true) end)
	local function typeName(x) local t = x.AccessoryType return typeof(t) == "EnumItem" and t.Name or tostring(t) end
	if okA then
		for _, x in ipairs(accA) do
			local tn = typeName(x)
			if x.IsLayered or (RIGID[tn] and tn ~= "Hat" and tn ~= "Hair") then table.insert(list, x) end
		end
	end
	if okB then
		local n = 0
		for _, x in ipairs(accB) do
			local tn = typeName(x)
			if not x.IsLayered and (tn == "Hat" or tn == "Hair") and n < 4 then table.insert(list, x) n += 1 end
		end
	end
	pcall(function() d:SetAccessories(list, true) end)
	-- skin (donor c): all six body colours
	local s = c or a
	d.HeadColor, d.TorsoColor = s.HeadColor, s.TorsoColor
	d.LeftArmColor, d.RightArmColor = s.LeftArmColor, s.RightArmColor
	d.LeftLegColor, d.RightLegColor = s.LeftLegColor, s.RightLegColor
	-- body: no bundle parts (keeps everyone a normal shape); everyday sizes
	d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 0, 0, 0, 0, 0
	d.HeightScale = clamp(a.HeightScale, 0.92, 1.05)
	d.WidthScale = clamp(a.WidthScale, 0.8, 1)
	d.DepthScale = clamp(a.DepthScale, 0.85, 1)
	d.HeadScale = clamp(a.HeadScale, 0.95, 1)
	d.BodyTypeScale = clamp(a.BodyTypeScale, 0, 0.3)
	d.ProportionScale = clamp(a.ProportionScale, 0, 0.3)
	-- people walk like people: keep the default animations (emotes/anim packs not copied)
	return d
end

-- one avatar for a new bot; nil means "use the fallback"
function BotAvatars.next()
	local a = take()
	if not a then return nil end
	local b = (#cache > 6 and rng:NextNumber() < 0.6) and take() or nil
	local c = (#cache > 6 and rng:NextNumber() < 0.7) and take() or nil
	local ok, d = pcall(BotAvatars.mix, a, b, c)
	if ok then return d end
	return nil
end

function BotAvatars.cacheCount() return #cache end

return BotAvatars

end)()
local BotNames = (function()
-- BotNames (Tab, v63, Oct 10 2026): human-looking Roblox usernames + display names for bots. Many different styles
-- mixed together (plain names with numbers, mashed words, keyboard gibberish, aesthetic lowercase, "TheReal...",
-- Roblox-suggestion style, first+last, alt accounts...), random lengths/casing/numbers. Follows Roblox username rules
-- (3–20 letters/digits, at most one underscore, not at the ends). Generated, never copied from a real account.
-- Unique within the server.
local Players = game:GetService("Players")
local BotNames = {}
local rng = Random.new()
local function pick(t) return t[rng:NextInteger(1, #t)] end
local function chance(p) return rng:NextNumber() < p end

local FIRST = { "tyler","maya","ethan","sophia","liam","ava","noah","emma","jayden","olivia","mason","chloe","logan","lily",
	"aiden","zoe","lucas","mia","caleb","ella","owen","harper","elijah","aria","carter","layla","wyatt","nora","jackson",
	"riley","gavin","kayla","brody","sadie","colton","bella","hunter","ruby","landon","jade","max","nina","kai","luna",
	"jake","abby","ryan","emily","dylan","grace","tristan","leah","eli","ivy","jace","maddie","finn","kenzie","cole",
	"brooke","zane","piper","declan","alyssa","miles","hailey","nate","jordyn","isaac","skye","adrian","daisy","ben",
	"tessa","sam","lexi","jonah","camila","diego","sofia","mateo","valeria","andre","jasmine","malik","aaliyah","trey",
	"nevaeh","jamal","imani","omar","amira","raj","priya","ahmed","yasmin","minh","linh","khoa","an","bao","jin","yuna",
	"hiro","sakura","leo","marco","gio","ana","luis","carlos","dani","zay","mikey","bryce","drew","alex","charlie",
	"quinn","reese","jesse","rowan","blake","parker","peyton","sky","josie","cash","axel","ezra","ronan","milo","theo" }
local LAST = { "smith","johnson","williams","brown","jones","garcia","miller","davis","martinez","lopez","wilson","anderson",
	"thomas","taylor","moore","martin","lee","thompson","white","harris","clark","lewis","young","walker","hall","allen",
	"king","wright","scott","green","baker","adams","nelson","hill","campbell","mitchell","carter","roberts","nguyen",
	"tran","pham","kim","park","patel","khan","rivera","cruz","reyes","ortiz","gomez","diaz","brooks","hayes","ross" }
local ADJ = { "cool","fast","happy","silly","sneaky","quiet","fluffy","crispy","spicy","sleepy","lucky","tiny","giant","angry",
	"chill","frozen","golden","rusty","shiny","salty","sour","sweet","wild","lazy","brave","crazy","dizzy","fuzzy","jumpy",
	"mighty","noisy","rapid","soggy","speedy","sunny","toasty","wavy","zesty","epic","purple","blue","red","green","pink",
	"orange","dark","bright","funky","goofy","grumpy","jolly","kind","loud","odd","proud","royal","smooth","sticky","super" }
local NOUN = { "pizza","taco","potato","chip","noodle","muffin","pickle","nugget","waffle","donut","cookie","pancake","burger",
	"apple","banana","mango","cherry","lemon","melon","bean","toast","cheese","bagel","pretzel","sushi","ramen","fries",
	"panda","tiger","fox","wolf","bear","duck","goose","frog","otter","koala","sloth","shark","whale","dolphin","bunny",
	"kitten","puppy","hamster","turtle","dragon","unicorn","dino","penguin","llama","raccoon","moose","owl","parrot",
	"rocket","comet","planet","star","cloud","storm","thunder","river","ocean","forest","mountain","pebble","rock",
	"ninja","pirate","knight","wizard","robot","alien","ghost","zombie","bandit","gamer","builder","runner","jumper" }
local AESTH = { "vanilla","peach","cherry","honey","luna","star","angel","bloom","daisy","berry","mochi","boba","cloud",
	"velvet","pixie","fairy","kitty","bunny","sugar","candy","coco","rose","lily","dream","moon","sky","snow","pearl" }
local GAMES = { "bloxburg","adoptme","brookhaven","jailbreak","bedwars","arsenal","tower","obby","doors","bladeball",
	"petsim","murder","royale","piggy","natural","flee","work","skywars","mm2","bloxfruits" }
local GAME_TAIL = { "fan","lover","pro","player","kid","girl","boy","god","noob","master","addict","queen","king" }
local KEYS = { "qwerty","asdf","zxcv","hjkl","qwe","asd","jkl","uiop","fghj","poiu","lkjh","mnbv" }
local CONS = "bcdfghjklmnpqrstvwxz"
local VOW = "aeiouy"

local function cap(s) return s:sub(1, 1):upper() .. s:sub(2) end
local function casing(s)
	local r = rng:NextNumber()
	if r < 0.45 then return s:lower() elseif r < 0.85 then return cap(s) else return s:upper() end
end
local function year() return tostring(rng:NextInteger(2007, 2016)) end
local function digits(n) local t = {} for i = 1, n do t[i] = tostring(rng:NextInteger(0, 9)) end return table.concat(t) end
local function num()
	local r = rng:NextNumber()
	if r < 0.25 then return year()
	elseif r < 0.45 then return year():sub(3)
	elseif r < 0.7 then return digits(rng:NextInteger(1, 2))
	elseif r < 0.9 then return digits(rng:NextInteger(3, 4))
	else return string.rep(tostring(rng:NextInteger(1, 9)), rng:NextInteger(2, 4)) end
end
local function gib(len)
	local t = {}
	for i = 1, len do
		local pool = (i % 2 == 0 and chance(0.6)) and VOW or CONS
		local k = rng:NextInteger(1, #pool)
		t[i] = pool:sub(k, k)
	end
	return table.concat(t)
end
local function sep() return chance(0.3) and "_" or "" end

local STYLES = {
	{ 14, function() return casing(pick(FIRST)) .. sep() .. num() end },                               -- tyler2009, Maya_27
	{ 12, function() return cap(pick(ADJ)) .. cap(pick(NOUN)) .. digits(rng:NextInteger(2, 4)) end },   -- CoolPizza2847
	{ 10, function() return casing(pick(NOUN)) .. sep() .. casing(pick(NOUN)) .. (chance(0.6) and num() or "") end }, -- PotatoChip_771
	{ 8, function() return gib(rng:NextInteger(4, 7)) .. (chance(0.5) and digits(rng:NextInteger(1, 4)) or "") end }, -- xkqzlr
	{ 6, function() local l = string.rep(string.char(rng:NextInteger(97, 122)), rng:NextInteger(3, 5)) return l .. digits(rng:NextInteger(2, 4)) end }, -- jjjj1234
	{ 7, function() local a = pick(AESTH) local last = a:sub(-1) return (chance(0.5) and a:gsub("a", "x", 1) or a) .. string.rep(last, rng:NextInteger(1, 2)) .. (chance(0.4) and pick({ "y", "ie", "z", "s" }) or "") end }, -- vxnillaa
	{ 6, function() return pick({ "TheReal", "ItsJust", "its", "Not", "Real", "iam", "Its" }) .. cap(pick(FIRST)) .. (chance(0.4) and pick({ "_YT", "TV", "_RBLX", "" }) or "") end }, -- TheRealDanny_YT
	{ 8, function() local f, l = pick(FIRST), pick(LAST) return (chance(0.5) and cap(f) .. sep() .. cap(l) or f .. l) .. (chance(0.5) and num() or "") end }, -- Liam_Carter08
	{ 5, function() return pick(GAMES) .. pick(GAME_TAIL) .. (chance(0.7) and num() or "") end },         -- bloxburglover33
	{ 5, function() return pick(KEYS) .. digits(rng:NextInteger(2, 5)) end },                            -- asdf9921
	{ 4, function() return casing(pick(FIRST)) .. pick({ "salt", "alt", "Alt", "_alt", "2", "backup" }) .. (chance(0.4) and tostring(rng:NextInteger(2, 4)) or "") end }, -- noahsalt2
	{ 5, function() return casing(pick(FIRST)) .. pick({ "x", "z", "o", "" }) .. gib(rng:NextInteger(1, 3)) .. (chance(0.5) and num() or "") end }, -- kaiz_7 style
	{ 4, function() return cap(pick(ADJ)) .. cap(pick(FIRST)) .. (chance(0.6) and num() or "") end },     -- SneakyLiam44
	{ 3, function() return pick({ "lil", "big", "mr", "ms", "sir", "only" }) .. sep() .. casing(pick(NOUN)) .. (chance(0.5) and num() or "") end },
}
local TOTAL = 0
for _, s in ipairs(STYLES) do TOTAL += s[1] end

-- Roblox username rules: 3-20 chars, [A-Za-z0-9_], max one underscore, no underscore at either end
function BotNames.valid(n)
	if #n < 3 or #n > 20 then return false end
	if n:find("[^%w_]") then return false end
	local _, u = n:gsub("_", "")
	if u > 1 then return false end
	if n:sub(1, 1) == "_" or n:sub(-1) == "_" then return false end
	return true
end

local used = {}
function BotNames.reset() table.clear(used) end

local function raw()
	local r = rng:NextNumber() * TOTAL
	for _, s in ipairs(STYLES) do
		r -= s[1]
		if r <= 0 then return s[2]() end
	end
	return STYLES[1][2]()
end

local function displayFor(user)
	local r = rng:NextNumber()
	if r < 0.55 then return user end
	if r < 0.85 then local f = pick(FIRST) return chance(0.5) and f or cap(f) end
	if r < 0.93 then return cap(pick(FIRST)) .. cap(pick(LAST):sub(1, 1)) end
	return pick(AESTH) .. string.rep(pick({ "a", "e", "y" }), rng:NextInteger(1, 2))
end

-- returns username, displayName (unique in this server, never the name of a player in it)
function BotNames.next()
	for _ = 1, 200 do
		local n = raw()
		if #n > 20 then n = n:sub(1, 20) end
		n = n:gsub("_+$", "")
		local key = n:lower()
		if BotNames.valid(n) and not used[key] and not Players:FindFirstChild(n) then
			used[key] = true
			return n, displayFor(n)
		end
	end
	local n = "player" .. digits(6)
	used[n] = true
	return n, n
end

return BotNames

end)()

local Players = game:GetService("Players")
print("pool", BotAvatars.POOL_SIZE)
local t0 = os.clock()
BotAvatars.startFiller()
while BotAvatars.cacheCount() < 30 and os.clock() - t0 < 60 do task.wait(1) end
print("cache", BotAvatars.cacheCount(), "in", math.floor(os.clock() - t0), "s")
local made, fails = 0, 0
local sigs = {}
for i = 1, 11 do
  local d = BotAvatars.next()
  if d then
    local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
    if ok then
      made += 1
      local acc = 0
      for _, c in ipairs(m:GetChildren()) do if c:IsA("Accessory") then acc += 1 end end
      local hasShirt = m:FindFirstChildOfClass("Shirt") ~= nil or m:FindFirstChildOfClass("ShirtGraphic") ~= nil
      local u, dn = BotNames.next()
      print(string.format("%s (%s) acc=%d shirt=%s pants=%s h=%.2f skin=%s", u, dn, acc, tostring(hasShirt), tostring(m:FindFirstChildOfClass("Pants") ~= nil), d.HeightScale, tostring(d.HeadColor)))
      m:Destroy()
    else fails += 1 print("create fail", m) end
  else fails += 1 end
end
print("made", made, "fails", fails, "cache left", BotAvatars.cacheCount())
