-- Made by tools/places.py, not by hand: who stands where in WoW Forever. The data is from ForeverDB
-- (github.com/foreverfraddons/forever-db), GNU General Public License 3, which has it from QuestieDB, VMaNGOS, cMaNGOS,
-- AllTheThings, Shortest Path Forever and players.
-- continent:x:y:side (1 Alliance, 2 Horde, 0 both):what they do:name. r repairs, i inn, s stable, a auctions, b bank, m mailbox,
-- c class and up to which level, p profession and up to which skill, f food, w water, o arrows, u bullets and the level of the best, g reagent.
local _, ns = ...
ns.STANDS = [[
0:-10008:65:1:w45:Joshua Maclure
0:-10129:1055:1:f45:Farmer Saldean
0:-10392:-3257:2:r:Grimnal
0:-10400:-3270:2:r:Hartash
0:-10407:-3257:2:r:Thralosh
0:-10407:-3266:2:r:Gharash
0:-10429:-3273:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Thultazor
0:-10438:-3307:2:c3/60:Ogromm
0:-10451:-3290:2:f45,w45:Thultash
0:-10464:-3265:2:m:Mailbox
0:-10464:-3268:2:s:Hekkru
0:-10472:-3339:2:c9/60:Kartosh
0:-10475:-3336:2:p171/300:Rogvar
0:-10487:-3259:2:i,f45,w45:Innkeeper Karakul
0:-10501:1022:1:o10,u10,w5:Quartermaster Lewis
0:-10502:-3253:2:c1/60:Malosh
0:-10507:-3328:2:c7/60:Haromm
0:-10509:-1156:1:w45:Barkeep Hann
0:-10515:-1311:1:g5140:Malissa
0:-10516:-1139:1:r,o40:Avette Fellwood
0:-10516:-1161:1:i,f45,w45:Innkeeper Trelayne
0:-10532:-1155:1:o25,u25,w15:Mabel Solaj
0:-10532:-1226:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Alyssa Eva
0:-10546:-1157:1:m:Mailbox
0:-10547:-1165:1:s:Steven Black
0:-10590:-1165:1:p164/225:Clarise Gnarltree
0:-10593:-1214:1:f45:Scott Carevin
0:-10595:-1163:1:r:Morg Gnarltree
0:-10596:-1256:1:p202/225:Finbus Geargrind
0:-10610:-1167:1:p186/300:Matt Johnson
0:-10617:-1154:1:r:Gavin Gnarltree
0:-10633:1189:1:f1:Christopher Hewen
0:-10638:1164:1:s:Kirk Maxwell
0:-10644:1158:1:m:Mailbox
0:-10653:1166:1:i,f45,w45:Innkeeper Heather
0:-10653:995:1:f45:Mike Miller
0:-10658:997:1:r,o10:William MacGregor
0:-10947:-3369:1:f45,w45:Bernie Heisten
0:-10950:-3455:1:r:Strumner Flintheel
0:-10958:1495:0:r:Defias Profiteer
0:-10996:-3388:1:m:Mailbox
0:-11296:-201:1:f45,o40,u40,w45:Corporal Bluth
0:-11504:1749:1:f45:Kriggon Talsone
0:-11622:-61:0:r:Jaquilina Dramet
0:-11850:1259:0:r:Rin'wosho the Trader
0:-1215:-1884:2:p165/300:Brumn Winterhoof
0:-1218:-2522:1:r:Samuel Hawke
0:-1221:-2540:0:f45,w45:Targot Jinglepocket
0:-12336:163:2:p182/300:Angrun
0:-12358:142:2:r:Krakk
0:-12358:156:2:r:Vharr
0:-12358:207:2:o40,u40,w35:Uthok
0:-12359:221:2:p185/300:Mudduk
0:-12388:146:2:m:Mailbox
0:-12389:228:2:c3/60:Kragg
0:-12398:195:2:p165/225:Brawn
0:-12410:204:2:r:Hragran
0:-12414:166:2:f45,w45:Nargatt
0:-12424:187:2:s:Durik
0:-12434:212:2:i,f45,w45:Innkeeper Thulbek
0:-12619:-111:2:p165/300:Se'Jib
0:-1276:-2506:1:f45:Narj Deepslice
0:-1276:-2539:1:o40,u40,w35:Vikki Lonsav
0:-1279:-2522:1:r:Jannos Ironwill
0:-14331:419:0:f1,w1:Kelsey Yance
0:-14341:415:0:r,o40:Haren Kanmae
0:-14359:367:0:r:Fargon Mortalak
0:-14362:372:0:r:Hurklor
0:-14364:402:0:u25:Mazk Snipeshot
0:-14369:417:0:r:Kizz Bluntstrike
0:-14379:413:0:r,f45,w45:Zarena Cromwind
0:-14380:366:0:r:Jansen Underwood
0:-14383:371:0:p164/300:Brikk Keencraft
0:-14398:407:0:a:Auctioneer Graves
0:-14417:517:0:m:Mailbox
0:-14417:524:0:a:Auctioneer O'reely
0:-14422:529:0:b:Rickle Goldgrubber
0:-14426:527:0:b:Viznik Goldgrubber
0:-14437:408:0:g5140:Sly Garrett
0:-14438:385:0:p197/225:Grarnik Goodstitch
0:-14444:434:0:f35:Wigcik
0:-14446:448:0:a:Auctioneer Kresky
0:-14449:468:0:p356/300:Myizz Luckycatch
0:-14451:510:0:c4/60:Ian Strom
0:-14452:495:0:f45,w45:Nixxrax Fillamug
0:-14454:479:0:s:Grimestack
0:-14458:495:0:i,f45,w45:Innkeeper Skindle
0:-14462:480:0:m:Mailbox
0:-14468:425:0:r:Qixdi Goodstitch
0:-14468:468:0:r:Jutak
0:-14481:452:0:p182/300:Flora Silverwind
0:-14487:432:0:p171/225:Jaxin Chong
0:-14:-952:2:f1,w1:Derak Nightfall
0:-1545:-1837:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Deneb Walker
0:-155:820:0:w45:Dalaran Brewmaster
0:-159:-867:2:r:Ott
0:-16:-908:2:p182/300:Aranae Venomblood
0:-17:-870:2:f45:Jason Lemieux
0:-20:-927:2:s:Theodore Mont Claire
0:-20:-929:2:m:Mailbox
0:-24:-321:1:r,o51,u51:Thanthaldis Snowgleam
0:-25:-935:2:o40,u40,w35:Kayren Soothallow
0:-2859:-1448:1:r:Wenna Silkbeard
0:-342:-717:0:r:Zixil
0:-3687:-720:1:p182/300:Telurinon Moonshadow
0:-3687:-725:1:r:Jennabink Powerseam
0:-36:-916:0:r:Zixil
0:-3704:-735:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Falkan Armonis
0:-3712:-834:1:o25,u25,w15:Neal Allen
0:-3746:-889:1:o25,u25,w15:Gruham Rumdnul
0:-3755:-849:1:r,o40:Edwina Monzor
0:-3756:-721:1:f45:Stuart Fleming
0:-3758:-856:1:r,o25:Naela Trance
0:-3763:-724:1:p356/300:Harold Riggs
0:-3790:-858:1:r,u40:Murndan Derth
0:-3791:-866:1:r:Brak Durnad
0:-3794:-825:1:s:Bethaine Flinthammer
0:-3794:-839:1:m:Mailbox
0:-3798:-867:1:r:Brahnmar
0:-3807:-824:1:g5140:Samor Festivus
0:-3823:-828:1:f45,w45:Mikhail
0:-3828:-832:1:i,f45,w45:Innkeeper Helbrek
0:-3839:-837:1:p129/300:Fremal Doohickey
0:-430:-1498:0:r:Kris Legace
0:-43:-973:2:p197/300:Daryl Stack
0:-4593:-908:1:c2/60:Beldruk Doombrow
0:-4596:-1016:1:r:Ingrys Stonebrow
0:-4596:-901:1:c2/60:Valgar Highforge
0:-4599:-1112:1:c9/60:Briarthorn
0:-4601:-1019:1:r:Maeva Snowbraid
0:-4602:-896:1:c2/60:Brandur Ironhammer
0:-4602:-919:1:c8/60:Nittlebur Sparkfizzle
0:-4604:-1118:1:c9/60:Thistleheart
0:-4605:-1069:1:r:Hjoldir Stoneblade
0:-4605:-921:1:c8/60:Juli Stormkettle
0:-4606:-1094:1:p356/300:Grimnur Stonebrand
0:-4609:-1110:1:c9/60,f45,w45:Alexander Calder
0:-4612:-909:1:c5/60:High Priest Rohan
0:-4613:-929:1:c8/60:Bink
0:-4614:-904:1:c5/60:Theodrus Frostbeard
0:-4614:-928:1:c8/60:Dink
0:-4618:-907:1:c5/60:Braenna Flintcrag
0:-4626:-913:1:c5/60:Toldren Deepiron
0:-4642:-1132:1:g5140:Tynnus Venomsprout
0:-4648:-1119:1:p633/300:Durtham Greldon
0:-4648:-1124:1:c4/60:Hulfdan Blackbeard
0:-4648:-1132:1:c4/60:Ormyr Flinteye
0:-4650:-1121:1:c4/60:Fenthwick
0:-4653:-894:1:r:Bingus
0:-4653:-896:1:r:Harick Boulderdrum
0:-4669:-3176:1:r:Nillen Andemar
0:-4705:-2699:1:f45:Greishan Ironstove
0:-4708:-1109:1:p186/300:Geofram Bouldertoe
0:-4708:-907:1:f45:Bimble Longberry
0:-4716:-1060:1:p197/150:Uthrar Threx
0:-4716:-926:1:f45:Bimble Longberry
0:-4716:-961:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Ginny Longberry
0:-4724:-1055:1:p197/225:Jormund Stonebrow
0:-4733:-1103:1:f45:Sraaz
0:-4735:-3260:1:p202/150:Deek Fizzlebizz
0:-4741:-1029:1:p393/300:Balthus Stoneflayer
0:-4743:-1020:1:p165/150:Gretta Finespindle
0:-4747:-1032:1:p165/225:Fimble Finespindle
0:-4757:-1155:1:f45:Sraaz
0:-4761:-1189:1:p185/300:Daryl Riknussun
0:-4766:-1187:1:f1,w1:Emrul Riknussun
0:-4788:-1129:1:p164/300:Bengus Deepforge
0:-4791:-1127:1:p164/150:Groum Stonebeard
0:-4794:-1128:1:p164/225:Rotgath Stonebeard
0:-4795:-1123:1:r:Thurgrum Deepforge
0:-4796:-1247:1:p202/225:Trixie Quikswitch
0:-4799:-1255:1:p202/300:Springspindle Fizzlegear
0:-4802:-1248:1:p202/150:Jemma Quikswitch
0:-4809:-1186:1:p333/225:Gimble Thistlefuzz
0:-4809:-1190:1:p333/150:Thonys Pillarstone
0:-4822:-2659:1:r:Gothor Brumn
0:-4828:-1285:1:m:Mailbox
0:-4841:-857:1:i,f45,w45:Innkeeper Firebrew
0:-4842:-861:1:w45:Gwenna Firebrew
0:-4846:-879:1:m:Mailbox
0:-4863:-1238:1:p171/150:Vosur Brakthel
0:-4863:-1240:1:p171/225:Tally Berryfizz
0:-4865:-865:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Barim Jurgenstaad
0:-4872:-972:1:r:Raena Flinthammer
0:-4875:-966:1:r:Mangorn Flinthammer
0:-4877:-1149:1:p129/300:Nissa Firestone
0:-4877:-964:1:r:Bromiir Ormsen
0:-4877:-990:1:b:Barnum Stonemantle
0:-4881:-1156:1:p182/300:Reyna Stonebranch
0:-4887:-998:1:b:Bailey Stonemantle
0:-4896:-1005:1:b:Soleil Stonemantle
0:-4910:-976:1:m:Mailbox
0:-4913:-1284:1:r,u40:Bretta Goldfury
0:-4914:-998:1:r:Grenil Steelfury
0:-4916:-997:1:r:Dolman Steelfury
0:-4919:-983:1:f35:Katrina Shimmerstar
0:-4921:-1281:1:r,o40:Skolmin Goldfury
0:-4924:-980:0:f1:Wulmort Jinglepocket
0:-4925:-948:1:f45:Myra Tyrngaarde
0:-4926:-979:0:f35,w25:Macey Jinglepocket
0:-4948:-902:1:a:Auctioneer Buckler
0:-4950:-1277:1:m:Mailbox
0:-4962:-1024:1:o40,u40,w35:Bryllia Ironbrand
0:-4963:-905:1:a:Auctioneer Redmuse
0:-4968:-918:1:a:Auctioneer Lympkin
0:-4969:-1285:1:w45:Edris Barleybeard
0:-4985:-1169:1:f45:Sognar Cliffbeard
0:-5003:-1161:1:f45:Sognar Cliffbeard
0:-5007:-1266:1:c3/60:Regnus Thundergranite
0:-5010:-1261:1:s:Ulbrek Firehand
0:-5010:-1274:1:c3/60:Olmin Burningbeard
0:-5030:-1147:1:r:Olthran Craghelm
0:-5033:-1139:1:r:Dolkin Craghelm
0:-5033:-1146:1:r:Lissyphus Finespindle
0:-5034:-1205:1:r:Hegnar Swiftaxe
0:-5036:-1235:1:c1/60:Bilban Tosslespanner
0:-5037:-1207:1:r:Brenwyn Wintersteel
0:-5037:-1208:1:r:Kelomir Ironhand
0:-5041:-1200:1:r,o25,u10:Thalgus Thunderfist
0:-5043:-1275:1:c3/60:Daera Brightspear
0:-5045:-1243:1:c1/60:Kelstrum Stonebreaker
0:-5048:-1270:1:c1/60:Kelv Sternhammer
0:-5198:55:1:p356/300:Paxton Ganter
0:-5210:-3105:1:f45:Khara Deepwater
0:-5218:-3112:1:p356/300:Warg Deepwater
0:-5287:-2982:1:r,u10:Vrok Blunderblast
0:-5344:-2932:1:r:Morhan Coppertongue
0:-5360:-2940:1:f45:Greishan Ironstove
0:-5364:319:1:r:Burdrak Harglhelm
0:-5366:-2954:1:m:Mailbox
0:-5367:-3015:1:p186/300:Brock Stoneseeker
0:-5372:-2949:1:s:Lina Hearthstove
0:-5378:-2974:1:i,f45,w45:Innkeeper Hearthstove
0:-5380:-3000:1:p182/300:Kali Healtouch
0:-5382:-2952:1:o10,u10,w5:Yanni Stoutheart
0:-5388:302:1:w45:Keeg Gibn
0:-5396:-3016:1:p171/150:Ghak Healtouch
0:-5402:-2968:1:f45:Honni Goldenoat
0:-542:-4609:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Mystic Yayo'jin
0:-548:39:1:r:Blacksmith Verringtan
0:-5515:-1296:1:r:Turuk Amberstill
0:-5529:-661:1:p186/300:Yarr Hammerstone
0:-5531:-669:1:p202/150:Bronk Guzzlegear
0:-5569:-429:1:r:Thrawn Boltar
0:-5576:-422:1:r:Boran Ironclink
0:-5582:-423:1:r:Gamili Frosthide
0:-5582:-431:1:p164/150:Tognus Flintfire
0:-5587:-537:1:c8/60:Magis Sparkmantle
0:-5587:-542:1:c2/60:Azar Stronghammer
0:-5591:-428:1:r:Grawn Thromwyn
0:-5591:-530:1:c5/60:Maxan Anvol
0:-5594:-546:1:p185/300:Gremlock Pilsnor
0:-5598:-522:1:o1,u1,w1:Kreg Bilmn
0:-5602:-531:1:i,f45,w45:Innkeeper Belm
0:-5604:-514:1:m:Mailbox
0:-5604:-521:1:p129/300:Thamner Pol
0:-5604:-540:1:c4/60:Hogral Bakkan
0:-5606:-513:1:s:Shelby Stoneflint
0:-5606:-530:1:c1/60:Granis Swiftaxe
0:-5619:-454:1:c3/60:Grif Wildheart
0:-5635:-4266:1:c3/60:Dargh Trueaim
0:-563:-4631:2:f1,w1:Otho Moji'ko
0:-5640:-529:1:c9/60:Gimrizz Shadowcog
0:-5641:-501:1:f1:Golorn Frostbeard
0:-5646:-4284:1:r,o10:Cliff Hadin
0:-5653:-4269:1:o10,u10,w5:Xandar Goodbeard
0:-5654:-4287:1:r,u25:Irene Sureshot
0:-5666:-1565:1:p185/300:Cook Ghilm
0:-5667:-4274:1:r:Kat Sampson
0:-5671:-1577:1:f45,w45:Kazan Mogosh
0:-5698:-1612:1:p186/300:Dank Drizzlecut
0:-5703:-3782:1:r:Aldren Cordon
0:-5714:-1590:1:r:Frast Dokner
0:-574:36:1:r:Blacksmith Verringtan
0:-575:-4623:2:s:Huntsman Markhor
0:-580:25:1:r:Blacksmith Verringtan
0:-590:-4548:2:r:Smith Slagtree
0:-596:-4560:2:r:Smith Slagtree
0:-600:-4610:2:m:Mailbox
0:-6016:-202:1:r,u10:Hegnar Rumbleshot
0:-6049:391:1:c9/6:Alamar Grimm
0:-6056:385:1:r:Durnan Furcutter
0:-6056:388:1:c8/6:Marryk Nurribit
0:-6057:394:1:c5/6:Branstock Khalder
0:-6085:382:1:c1/6:Thran Khorman
0:-6092:365:1:c3/6:Thorgas Grimson
0:-6094:405:1:c4/6:Solm Hargrin
0:-6101:391:1:r:Rybrad Coldbank
0:-6104:384:1:r:Grundel Harkin
0:-6121:382:1:c2/8:Bromos Grummner
0:-6227:320:1:f1,o1,u1,w1:Adlin Pridedrift
0:-622:-4583:2:i,f45,w45:Lard
0:-623:-4534:2:o40:Renn'az
0:-626:-4668:2:p356/300:Katoom the Angler
0:-6524:-1189:0:r,f45,o40,u40,w45:Master Smith Burninate
0:-6609:-3408:1:w25:Prospector Ryedol
0:-6650:-2149:2:i,f45,w45:Innkeeper Shul'kar
0:-6651:-2157:2:o40,u40,w35:Grawl
0:-6673:-2151:2:r:Sranda
0:-6674:-2174:2:m:Mailbox
0:-6679:-2170:2:s:Greth
0:-6760:-3136:0:r:Jazzrik
0:-6842:-3639:2:p165/300:Thorkaf Dragoneye
0:-6:-942:2:i,f45,w45:Innkeeper Shay
0:-7215:-1249:1:r:Graw Cornerstone
0:-7230:-1741:1:p165/300:Sarah Tanner
0:-7460:-2202:0:r:Yuka Screwspigot
0:-7498:-2191:2:f45,w45:Gruna
0:-755:1497:0:r:Wallace the Blind
0:-774:-499:1:f1,w1:Micha Yance
0:-775:-506:1:o40,u40,w35:Sarah Raycroft
0:-816:-572:1:r:Robert Aebischer
0:-820:-493:1:f45:Bront Coldcleave
0:-8347:644:1:p202/225:Lilliam Sparkspindle
0:-8350:648:1:p202/150:Sprite Jumpsprocket
0:-8354:-2734:1:f45,w45:Gabrielle Chase
0:-8366:-2763:1:r:Felder Stover
0:-836:-3538:0:f45,w45:Kosco Copperpinch
0:-8388:693:1:r:Kathrum Axehand
0:-8410:549:1:c3/60:Ulfir Ironbeard
0:-8413:541:1:c3/60:Thorfin Stoneshield
0:-8416:553:1:c3/60:Einris Brightspear
0:-8419:647:1:r,u10:Thulman Flintcrag
0:-8424:617:1:p164/225:Therum Deepforge
0:-8425:609:1:p164/150:Dane Lindgren
0:-8433:555:1:s:Jenova Stoneshield
0:-8433:624:1:r:Kaita Deepforge
0:-8434:693:1:p186/300:Gelman Stonehand
0:-846:-3508:2:r:Rutherford Twing
0:-849:-583:1:w45:Barkeep Kelly
0:-8512:862:1:c5/60:High Priestess Laurena
0:-8513:802:1:p129/300:Shaina Fuller
0:-8520:863:1:c5/60:Brother Joshua
0:-8521:796:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Brother Cassius
0:-852:-547:1:m:Mailbox
0:-8548:815:1:c5/60:Brother Benjamin
0:-854:-547:1:s:Wesley
0:-8564:881:1:c2/60:Katherine the Pure
0:-8573:861:1:c2/60:Arthur the Faithful
0:-8578:881:1:c2/60:Lord Grayson Shadowbreaker
0:-857:-571:1:i,f45,w45:Innkeeper Anderson
0:-859:-560:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177,g5140:Jaysin Lanyda
0:-8608:358:1:f1,w1:Erika Tate
0:-8610:388:1:w45:Elly Langston
0:-8611:365:1:p185/300:Stephen Ryback
0:-8621:744:1:f45,w45:Orphan Matron Nightingale
0:-8625:394:1:w45:Elly Langston
0:-8634:887:1:r:Gregory Ardus
0:-8637:428:1:m:Mailbox
0:-864:-569:1:f45,w45:Neema
0:-8660:381:1:r:Heinrich Stone
0:-8661:454:1:r:Gerik Koen
0:-8663:793:1:r:Agustus Moulaine
0:-8664:521:1:r:Bryan Cross
0:-8667:798:1:r:Theresa Moulaine
0:-8670:477:1:r:Mayda Thane
0:-8689:323:1:c1/60:Wu Shen
0:-8689:326:1:c1/60:Ilsa Corbin
0:-8702:382:1:r:Osric Strang
0:-8705:330:1:c1/60:Ander Germaine
0:-8706:376:1:r:Wilhelm Strang
0:-8714:474:1:r:Seoman Griffith
0:-8716:469:1:p393/300:Maris Granger
0:-8724:1180:1:p182/300:Shylamiir
0:-8724:469:1:p165/150:Randal Worth
0:-8726:477:1:p165/225:Simon Tanner
0:-8728:1103:1:c5/60:Nara Meideros
0:-8738:983:1:s:Sylista
0:-8742:1096:1:c11/60:Theridran
0:-8751:1125:1:c11/60:Maldryn
0:-8752:378:1:c4/60:Osborne the Night Man
0:-8759:389:1:r:Officer Areyn
0:-8774:647:1:r:Aldric Moore
0:-8774:710:1:r:Lisbeth Schneider
0:-8776:1100:1:c11/60:Sheldras Moontree
0:-8777:646:1:r:Lara Moore
0:-8781:645:1:r:Carla Granger
0:-8788:610:1:r,o25:Marda Weller
0:-8790:328:1:c4/60:Lord Tony Romano
0:-8790:607:1:r:Gunther Weller
0:-8792:703:1:r,o25,u40:Lina Stover
0:-8795:709:1:r,o40:Frederick Stover
0:-8797:1083:1:m:Mailbox
0:-8803:767:1:p356/300:Arnold Leland
0:-8808:328:1:g5140:Jasper Fel
0:-8808:639:0:f35,w25:Guchie Jinglepocket
0:-8808:642:0:f1:Khole Jinglepocket
0:-8815:660:1:a:Auctioneer Jaxon
0:-8817:357:1:g5140:Sloan McCoy
0:-8821:598:1:f1:Edna Mullby
0:-8822:660:1:a:Auctioneer Fitch
0:-8824:666:1:a:Auctioneer Chilton
0:-8832:543:1:f45:Thomas Miller
0:-8832:596:1:f1,o40,u40,w35:Thurman Mullby
0:-8846:566:1:f45:Elaine Trias
0:-8847:570:1:f45,w45:Ben Trias
0:-8850:801:1:p333/150:Betty Quin
0:-8852:-188:1:c8/6:Khelden Bremen
0:-8854:-193:1:c5/6:Priestess Anetta
0:-8858:804:1:p333/225:Lucan Cordell
0:-8862:805:1:r:Ardwyn Cailen
0:-8863:-211:1:c4/6:Jorik Kerridan
0:-8863:802:1:r:Allan Hafgan
0:-8864:626:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Kyra Boucher
0:-8865:632:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Keldric Boucher
0:-8865:658:1:f35:Emmithue Smails
0:-8868:674:1:i,f45,w45:Innkeeper Allison
0:-8877:652:1:m:Mailbox
0:-8898:-115:1:r:Dermot Johns
0:-8898:-120:1:r:Godric Rothgar
0:-8902:-113:1:f1,o1,u1,w1:Brother Danil
0:-8909:-104:1:r:Janos Hammerknuckle
0:-8915:-215:1:c2/8:Brother Sammuel
0:-8918:-208:1:c1/6:Llane Beshere
0:-8927:-196:1:c9/6:Drusilla La Salle
0:-8931:606:1:b:Olivia Burnside
0:-8935:613:1:b:Newton Burnside
0:-8938:801:1:p197/300:Georgio Bolero
0:-8939:621:1:b:John Burnside
0:-8940:794:1:p197/150:Lawrence Schneider
0:-8946:799:1:r:Duncan Cullen
0:-8951:899:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Owen Vaughn
0:-8959:816:1:p197/225:Sellandus
0:-8963:822:1:r:Wynne Larson
0:-8965:808:1:r:Evan Larson
0:-8970:780:1:p182/300:Tannysa
0:-8971:1030:1:c9/60:Ursula Deline
0:-8980:1041:1:c9/60:Demisette Cloyce
0:-8988:759:1:p171/150:Tel'Athir
0:-8989:1034:1:c9/60:Sandahl
0:-8990:862:1:c8/60:Jennea Cannon
0:-8993:756:1:p171/225:Lilyssia Nightbreeze
0:-8995:948:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Charys Yserian
0:-9006:885:1:c8/60:Elsharin
0:-9013:867:1:c8/60:Maginor Dumas
0:-902:-558:1:p356/300:Donald Rabonne
0:-9035:844:1:m:Mailbox
0:-9056:153:1:p171/150:Alchemist Mallory
0:-9060:149:1:p182/300:Herbalist Pomeroy
0:-910:-3535:2:o40,u40,w35:Graud
0:-912:-3525:2:i,f45,w45:Innkeeper Adegwa
0:-9171:-2115:1:g5140:Gerald Crawley
0:-9173:-2088:1:r,u25:Henry Chapal
0:-9201:-2151:1:f45:Sherman Femmel
0:-9204:-2065:1:p185/300:Crystal Boughman
0:-9204:-2149:1:f1,w1:Gloria Femmel
0:-9211:-2151:1:f45,w45:Bartender Wental
0:-9216:-2067:1:f45,w45:Gretchen Vogel
0:-9224:-2157:1:i,f35,w45:Innkeeper Brianna
0:-9234:-2159:1:r,o40:Kimberly Hiett
0:-9238:-2042:1:p182/300:Alma Jainrose
0:-9245:-2028:1:f45:Lamar Veisilli
0:-9247:-2241:1:r:Dorin Songblade
0:-9248:-2144:1:m:Mailbox
0:-9248:-2234:1:r:Kara Adams
0:-9249:-2153:1:s:Penny
0:-9260:-2195:1:o10,u10,w15:Lindsay Ashlock
0:-9268:-2168:1:f45:Vernon Hale
0:-928:-3526:2:m:Mailbox
0:-928:-3528:2:s:Tharlidun
0:-9315:-2157:1:p356/300:Matthew Hooper
0:-931:-529:1:f45:Hal McAllister
0:-934:-3477:2:r,o40:Mu'uta
0:-9376:-74:1:p165/150:Adele Fielder
0:-9380:-70:1:p393/300:Helene Peltskinner
0:-9382:-117:1:p356/300:Lee Brown
0:-9456:46:1:m:Mailbox
0:-9457:29:1:p129/300:Michelle Belle
0:-9457:88:1:p164/150:Smith Argus
0:-9458:100:1:r:Kurran Steele
0:-9460:8:1:f45,w45:Barkeep Dobbins
0:-9461:33:1:c5/60:Priestess Josetta
0:-9462:109:1:c1/60:Lyria Du Lac
0:-9462:88:1:r:Andrew Krighton
0:-9463:16:1:i,f45,w45:Innkeeper Farley
0:-9465:10:1:o1,u1,w1:Brog Hamfist
0:-9465:94:1:r:Corina Steele
0:-9466:0:1:f45:Toddrick
0:-9466:13:1:c4/60:Keryn Sylvius
0:-9466:48:1:s:Erma
0:-9467:-5:1:p185/300:Tomas
0:-9468:109:1:c2/60:Brother Wilhelm
0:-9468:62:1:f45,w45:Kira Songshine
0:-9469:-1355:1:r,o10:Rallic Finn
0:-9472:34:1:c8/60:Zaldimar Wefhellt
0:-9473:-5:1:c9/60:Maximillian Crowe
0:-9483:-1356:1:f1,o1,u1,w1:Drake Lindgren
0:-948:-3537:2:f45:Uttnar
0:-9494:84:1:f1:Tharynn Bouden
0:-9537:-1214:1:p197/150:Eldrin
0:-9537:-31:1:f45,w45:Kira Songshine
0:-9541:-716:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Dawn Brightstar
0:-9548:-710:1:r:Morley Eberlein
0:-9561:70:0:w35:Sylannia
0:-9564:72:0:f45:Stamp Thunderhorn
0:-9576:-718:1:p333/300:Kitta Firewind
0:-9603:-3487:1:r:Bernard Brubaker
0:-9607:-3499:1:p393/300:Wilma Ranthal
0:-9634:699:1:w45:Sergeant De Vries
0:-9650:661:1:r:Veldan Lightfoot
0:-9652:655:1:r:Quartermaster Hicks
0:-9654:660:1:r:Quartermaster Hudson
0:-9858:366:1:f45:Homer Stonefield
0:-9:-905:2:p171/225:Serge Hinott
0:1086:-2574:0:f45,w45:Baker Masterson
0:1401:385:2:p171/225:Doctor Marsh
0:1404:143:2:p202/225:Franklin Lloyd
0:1404:426:2:p171/150:Doctor Martin Felben
0:1407:59:2:c4/60:Gregory Charles
0:1408:415:2:p171/300:Doctor Herbert Halsey
0:1410:150:2:p202/150:Graham Van Talen
0:1417:69:2:c4/60:Carolyn Ward
0:1420:56:2:c4/60:Miles Dexter
0:1468:341:2:f1:Boyle
0:1482:274:2:p333/225:Lavinia Crowe
0:1492:273:2:p333/150:Malcomb Wynn
0:1499:200:2:p393/300:Killian Hagey
0:1504:193:2:p165/150:Dan Golthas
0:1505:198:2:r:Gillian Moore
0:1510:200:2:p165/225:Arthur Moore
0:1525:171:2:p129/300:Mary Edras
0:1542:225:2:a:Auctioneer Leeka
0:1542:255:2:a:Auctioneer Epitwee
0:1550:152:2:g5140:Ezekiel Graves
0:1554:258:2:f1:Felicia Doan
0:1559:248:2:f45,w45:Tawny Grisette
0:1560:130:2:r:Nathaniel Steenwick
0:1561:355:2:p182/300:Martha Alliestar
0:1562:134:2:r:Charles Seaton
0:1565:210:2:o40,u40,w45:Eleanor Rusk
0:1579:188:2:a:Auctioneer Stockton
0:1581:293:2:a:Auctioneer Rhyker
0:1590:277:2:p185/300:Eunice Burch
0:1591:240:2:b:William Montague
0:1596:236:2:b:Mortimer Montague
0:1596:244:2:b:Ophelia Montague
0:15:-1628:0:g5140:Smudge Thunderwood
0:1600:241:2:b:Randolph Montague
0:1602:275:2:f1,w1:Ronald Burch
0:1610:187:2:a:Auctioneer Yarly
0:1610:283:2:r:Gordon Wendham
0:1611:293:2:a:Auctioneer Tricket
0:1616:287:2:r:Louis Warren
0:1622:264:2:f45,w45:Tawny Grisette
0:1624:272:2:r:Timothy Weldon
0:1628:205:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Thomas Mordan
0:1629:218:0:f1:Nardstrum Copperpinch
0:1630:275:2:r:Walter Ellingson
0:1630:348:2:r,o40:Abigail Sawyer
0:1631:219:0:f35,w25:Jaycrue Copperpinch
0:1633:219:0:m:Mailbox
0:1635:223:2:i,f45,w45:Innkeeper Norman
0:1635:261:2:r:Lauren Newcomb
0:1637:226:2:s:Anya Maulray
0:1638:336:2:p186/300:Brom Killian
0:1639:259:2:f1:Daniel Bartlett
0:1648:224:2:a:Auctioneer Cain
0:1649:255:2:a:Auctioneer Naxxremis
0:1654:365:2:f45,w45:Joanna Whitehall
0:1666:310:2:r:Geoffrey Hartwell
0:1668:309:2:r,o25:Benijah Fenner
0:1669:307:2:r:Francis Eliot
0:1678:99:2:p356/300:Armand Cromwell
0:1681:194:2:p197/300:Josef Gregorian
0:1682:201:2:p197/225:Rhiannon Davis
0:1682:285:2:p164/225:James Van Brunt
0:1685:284:2:r:Samuel Van Brunt
0:1687:201:2:p197/150:Victor Ward
0:1689:190:2:r:Lucille Castleton
0:1692:296:2:p164/150:Basil Frye
0:1693:198:2:r:Sheldon Von Croy
0:1693:282:2:r:Mirelle Tremayne
0:1702:207:2:r:Sydney Upton
0:1706:206:2:r:Zane Bradford
0:1707:174:2:f45,w45:Morley Bates
0:1707:271:2:r,u40:Nicholas Atwood
0:1757:417:2:c5/60:Father Lazarus
0:1760:131:2:f45,w45:Morley Bates
0:1761:403:2:c5/60:Aelthalyste
0:1767:418:2:c1/60:Baltus Fowler
0:1776:20:2:c9/54:Richard Kerwin
0:1776:400:2:c5/60:Father Lankester
0:1776:410:2:c1/60:Angela Curthas
0:1776:46:2:c9/60:Kaal Soulreaper
0:1777:79:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Hannah Akeley
0:1780:423:2:c1/60:Christoph Walker
0:1780:44:2:c9/60:Luther Pickman
0:1785:-729:0:r:Argent Quartermaster Hasana
0:1788:58:2:c8/58:Kaelystia Hatebringer
0:1791:53:2:c8/60:Pierce Shackleton
0:1814:56:2:c8/60:Anastasia Hartwell
0:1836:1569:2:r:Harold Raims
0:1839:1637:2:c9/6:Maximillion
0:1842:1570:2:r:Blacksmith Rand
0:1847:1636:2:c8/6:Isabella
0:1848:1628:2:c5/6:Dark Cleric Duesten
0:1859:1569:2:r:Archibald Kava
0:1860:1563:2:c4/6:David Trias
0:1862:1556:2:c1/6:Dannal Stern
0:1866:1574:2:f1,o1,u1,w1:Joshua Kien
0:1:-1581:0:c4/60:Fahrad
0:2026:77:2:p165/150:Shelene Rhobart
0:2029:70:2:p393/300:Rand Rhobart
0:2152:-5265:0:f45,o40,u40,w45:Caretaker Alen
0:2157:657:2:r:Constance Brisboise
0:2165:657:2:p197/150:Bowen Brisboise
0:2229:317:2:r:Oliver Dwor
0:2238:312:2:r:Abe Winters
0:2239:255:2:m:Mailbox
0:2246:240:2:p129/300:Nurse Neela
0:2246:308:2:r:Eliza Callen
0:2253:270:2:o1,u1,w1:Mrs. Winters
0:2255:238:2:c1/60:Austil de Mon
0:2257:233:2:c8/60:Cain Firesong
0:2259:250:2:c9/60:Rupert Boch
0:2260:276:2:f1:Abigail Shiel
0:2261:-5321:0:r:Craftsman Wilhelm
0:2265:251:2:c5/60:Dark Cleric Beryl
0:2265:348:2:p171/150:Carolai Anise
0:2266:321:2:s:Morganus
0:2267:332:2:p182/75:Faruza
0:2270:245:2:i,f45,w45:Innkeeper Renee
0:2271:243:2:c4/60:Marion Call
0:2284:242:2:p333/150:Vance Undergloom
0:2290:-5318:0:m:Mailbox
0:2301:-5345:0:i,f45,w45:Jessica Chambers
0:2302:-2:2:p356/300:Clyde Kellen
0:2310:397:2:f45:Hamlin Atkins
0:2936:-2745:0:f45:Augustus the Touched
0:294:-2116:1:m:Mailbox
0:306:-2130:1:s:Killium Bouldertoe
0:334:-2092:1:r:Harggan
0:350:-2090:1:p165/300:Drakk Stonehand
0:381:-2128:1:f45,w45:Truk Wildbeard
0:394:-976:2:r,o51,u51:Jekyll Flandring
0:395:-2097:1:i,f45,w45:Innkeeper Thulfram
0:400:-2120:1:i,f45,w45:Innkeeper Thulfram
0:407:-953:0:f45,w45:Dillord Copperpinch
0:496:1648:2:g5140:Patrice Dwyer
0:4:-338:0:f45,w45:Mirvyna Jinglepocket
0:504:1627:2:m:Mailbox
0:509:1630:2:r:Sebastian Meloche
0:511:1636:2:i,f45,w45:Innkeeper Bates
0:514:1625:2:s:Sarah Goode
0:516:1636:2:p164/150:Guillaume Sorouy
0:534:1627:2:p186/300:Johan Focht
0:550:1603:2:o10,u10,w5:Edwin Harly
0:553:1600:2:f45:Gwyn Farrow
0:566:1560:2:r,o10:Nadia Vernon
0:568:1569:2:r:Andrea Boynton
0:572:1577:2:r:Alexandre Lefevre
0:950:-1436:1:r:Leonard Porter
0:967:-1425:0:r:Argent Quartermaster Lightspark
1:-1002:-1612:0:r:Kiknikle
1:-1007:260:2:c5/60:Malakai Cross
1:-1009:-3652:0:o10,u10,w15:Jazzik
1:-1035:-3676:0:m:Mailbox
1:-1036:-3678:0:s:Reggifuz
1:-1038:-289:2:c11/60:Sheal Runetotem
1:-1039:-282:2:c11/60:Turak Runetotem
1:-1050:-3665:0:i,f45,w45:Innkeeper Wiley
1:-1057:-289:2:c11/60:Kym Wildmane
1:-1068:-4778:2:p356/300:Lau'Tiki
1:-1081:30:2:p171/225:Bena Winterhoof
1:-1090:29:2:p171/150:Kray
1:-1111:48:2:p333/225:Teg Dawnstrider
1:-1118:51:2:p333/150:Mot Dawnstrider
1:-1131:-5:2:p182/300:Komin Winterhoof
1:-1145:1931:2:f45,w45:Harnor
1:-1146:23:2:f45:Nan Mistrunner
1:-1146:75:2:p165/225:Tarn
1:-1146:83:2:p165/300:Una
1:-1150:53:2:p393/300:Mooranta
1:-1152:78:2:p165/150:Mak
1:-1153:71:2:r:Grod
1:-1158:63:2:r:Tagain
1:-1159:55:2:p197/150:Vhan
1:-1162:70:2:r:Fela
1:-1166:52:2:p197/225:Tepa
1:-1168:26:2:r,o40:Kuna Thunderhorn
1:-1173:-69:2:p356/300:Kah Mistrunner
1:-1183:-29:2:f45:Kaga Mistrunner
1:-1189:-1:2:r:Sunn Ragetotem
1:-1199:111:2:a:Auctioneer Gullem
1:-1210:95:2:a:Auctioneer Stampi
1:-1215:-16:2:f1,w1:Naal Mistrunner
1:-1220:-13:2:p185/300:Aska Mistrunner
1:-1220:84:2:f45:Fyr Mistrunner
1:-1232:137:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Chepi
1:-1233:-22:2:r:Sura Wildmane
1:-1233:106:2:p164/225:Karn Stonehoof
1:-1237:101:2:r:Taur Stonehoof
1:-1237:1750:2:p165/225:Narv Hidecrafter
1:-1239:39:2:r:Ahanu
1:-1242:1734:2:r:Muuran
1:-1244:-36:2:r:Kard Ragetotem
1:-1244:105:2:p164/150:Thrag Stonehoof
1:-1244:41:2:r:Hewa
1:-1244:47:2:r:Elki
1:-1247:-63:2:r,u40:Hogor Thunderhoof
1:-1248:-48:2:r:Delgo Ragetotem
1:-1250:-35:2:r:Ohanko
1:-1253:158:2:p186/300:Brek Stonehoof
1:-1253:25:2:b:Chesmu
1:-1256:-39:2:r:Etu Ragetotem
1:-1258:20:2:b:Torn
1:-1259:60:2:f35,w25:Whulwert Copperpinch
1:-1262:61:0:f1:Seersa Copperpinch
1:-1263:24:2:b:Atepa
1:-1263:45:2:m:Mailbox
1:-1269:46:2:s:Bulrug
1:-1275:109:0:f1:Seersa Copperpinch
1:-1284:84:2:r,u10:Jyn Stonehoof
1:-1295:92:2:f1:Shadi Mistrunner
1:-1300:111:2:f1,o40,u40,w35:Kuruk
1:-1300:38:2:i,f45,w45:Innkeeper Pala
1:-1349:-1130:0:p202/150:Twizwick Sprocketgrind
1:-1445:-84:2:c1/60:Ker Ragetotem
1:-1454:-100:2:c3/60:Urek Thunderhorn
1:-1458:-81:2:c1/60:Torm Ragetotem
1:-1465:-94:2:c3/60:Kary Thunderhorn
1:-1473:-78:2:c1/60:Sark Ragetotem
1:-1475:-81:2:c3/60:Holt Thunderhorn
1:-1585:164:0:w35:Sylannia
1:-1585:168:0:f45:Stamp Thunderhorn
1:-1593:3150:2:i,f45,w45:Innkeeper Sikewa
1:-1606:3114:2:s:Aboda
1:-1609:3119:2:m:Mailbox
1:-1636:3057:2:f1,w1:Wulan
1:-1638:3189:2:p393/300:Malux
1:-1677:3073:2:r:Hae'Wilani
1:-1702:3113:2:o40,u40,w35:Tukk
1:-1719:3213:2:p356/300:Lui'Mala
1:-188:-348:2:f45,w45:Denni'ka
1:-1927:2413:0:o40,u40,w35:Super-Seller 680
1:-2180:-409:2:c3/60:Yaw Sharpmane
1:-2248:-308:2:o1,u1,w1:Moorat Longstride
1:-2252:-288:2:p393/300:Yonn Deepcut
1:-2255:-287:2:p165/150:Chaw Stronghide
1:-2263:-285:2:p185/300:Pyall Silentstride
1:-2266:-324:2:f1:Wunna Darkmane
1:-2276:-289:2:r,u10:Kennah Hawkseye
1:-2280:-298:2:r:Mahnott Roughwound
1:-2283:-306:2:r:Varg Windwhisper
1:-2284:-310:2:r:Harant Ironbrace
1:-2299:-438:2:c7/60:Narm Skychaser
1:-2316:-443:2:c11/60:Gennia Runetotem
1:-2338:-367:2:m:Mailbox
1:-2340:-355:2:s:Seikwa
1:-2348:-496:2:c1/60:Krang Stonehoof
1:-2350:-1968:2:s:Kelsuwa
1:-2351:-239:2:p356/300:Uthan Stillwater
1:-2352:-1945:2:m:Mailbox
1:-2357:-357:2:p129/300:Vira Younghoof
1:-2365:-347:2:i,f45,w45:Innkeeper Kauth
1:-2374:-1949:2:r:Sanuye Runetotem
1:-2376:-1996:2:i,f45,w45:Innkeeper Byula
1:-2379:-399:2:f45,w45:Jhawna Oatwind
1:-2380:-1945:2:p393/300:Dranh
1:-2400:-1930:2:p197/225:Mahani
1:-2402:-1911:2:f45:Gahroot
1:-2404:-1921:2:p165/225:Krulmoo Fullmoon
1:-2865:-226:2:c3/6:Lanka Farshot
1:-2874:-265:2:c7/6:Meela Dawnstrider
1:-2874:-269:2:c11/6:Gart Mistrunner
1:-2880:-213:2:c1/6:Harutt Thunderhorn
1:-2894:-279:2:f1,o1,u1,w1:Kawnie Softbreeze
1:-2919:-220:2:r:Varia Hardhide
1:-2926:-216:2:r:Marjak Keenblade
1:-2927:-223:2:r:Bronk Steelrage
1:-2941:-246:2:f45,w45:Moodan Sungrain
1:-3087:-2839:2:r,o40:Zanara
1:-3096:-2891:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Balai Lok'Wein
1:-3113:-2886:2:r:Krak
1:-3117:-2902:2:f45,w45:Ogg'marr
1:-3146:-2874:2:r:Zulrg
1:-341:-2575:2:p164/225:Traugh
1:-344:-2558:2:r:Hraq
1:-350:-2567:2:r:Jahan Hawkwing
1:-351:-2557:2:r,o10,u10:Uthrok
1:-357:-2569:2:r:Nargal Deatheye
1:-3616:-4471:1:i,f45,w45:Innkeeper Janene
1:-3616:-4475:1:w45:Bartender Lillian
1:-3617:-4487:1:f45:Craig Nollward
1:-3618:-4438:1:m:Mailbox
1:-3626:-4440:1:s:Michael
1:-3691:-4554:1:f45:Dwane Wertle
1:-3693:-4513:1:c2/60:Brother Karman
1:-3697:-4335:1:p182/300:Brant Jasperbloom
1:-3701:-4332:1:p171/225:Alchemist Narett
1:-3709:-4513:1:r:Piter Verance
1:-3712:-4519:1:r,u40:Torq Ironblast
1:-3728:-4538:1:c1/60:Captain Evencane
1:-3780:-4542:1:r,o40:Jensen Farran
1:-3786:-4367:1:r:Marie Holdston
1:-3798:-4368:1:r:Hans Weston
1:-3843:-4516:1:o40,u40,w35:Charity Mipsy
1:-3847:-4449:1:p197/300:Timothy Worthington
1:-392:-2620:2:s:Sikwa
1:-393:-2642:2:w45:Larhka
1:-404:-2709:2:f45:Zargh
1:-407:-2645:2:i,f45,w45:Innkeeper Boorand Plainswind
1:-411:-2613:2:o10,u10,w5:Barg
1:-428:-2585:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177,g5140:Hula'mahi
1:-4295:3200:1:p356/300:Brannock
1:-4317:3293:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Jadenvis Seawatcher
1:-4326:161:2:c11/60:Jannos Lighthoof
1:-4340:249:2:r:Worb Strongstitch
1:-4345:3313:1:r:Pratt McGrubben
1:-4361:266:2:p393/300:Kulleg Stonehorn
1:-4364:3284:1:f45,w45:Mardrack Greenwell
1:-4365:273:2:p165/300:Hahrana Ironhide
1:-4366:3255:1:s:Antarius
1:-4366:3302:1:r:Dulciea Frostmoon
1:-4372:265:2:s:Shyrka Wolfrunner
1:-4374:161:2:p182/300:Ruw
1:-4379:3312:1:o40,u40,w35:Faralorn
1:-4382:3289:1:i,f45,w45:Innkeeper Shyria
1:-4395:3174:1:p171/300:Kylanna Windwhisper
1:-4396:3269:1:m:Mailbox
1:-4400:194:2:f45,w45:Loorana
1:-4405:238:2:m:Mailbox
1:-4417:3249:1:p333/225:Xylinnia Starshine
1:-4448:254:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Tarhus
1:-444:-2649:2:m:Mailbox
1:-4460:243:2:i,f45,w45:Innkeeper Greul
1:-4485:234:2:r,o40,u40:Cawind Trueaim
1:-4492:-768:1:r:Rendow
1:-4510:3285:1:f35,w45:Harklane
1:-451:-2684:2:f45:Moorane Hearthgrain
1:-4524:-773:1:p165/300:Caryssia Moonhunter
1:-4902:-1360:2:f45,w45:Laer Stepperunner
1:-529:-2667:2:p197/150:Kil'hala
1:-535:-2980:2:p185/300:Duhng
1:-540:-2672:2:r:Halija Whitestrider
1:-5453:-2408:2:r,o40,u40:Starn
1:-5456:-2420:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Montarr
1:-5464:-2451:2:m:Mailbox
1:-5465:-2447:2:s:Awenasa
1:-5468:-2433:2:f45,w45:Turhaw
1:-5477:-2454:2:o25,u25,w15:Jawn Highmesa
1:-5478:-2460:2:i,f45,w45:Innkeeper Abeqwa
1:-555:-2967:2:f45,w1:Tarban Hearthgrain
1:-560:-4217:2:f45,w45:Zlagk
1:-565:-4214:2:f1,o1,u1,w1:Duokna
1:-582:-4103:2:r:Rarc
1:-582:-4110:2:r:Huklah
1:-589:-4102:2:r:Kzan Thornslash
1:-589:-4145:2:c4/6:Rwag
1:-607:-4112:2:c9/6:Nartok
1:-6144:-1099:0:r:Gibbert
1:-6157:-1068:0:f45,o40,u40,w45:Nergal
1:-617:-4202:2:c5/6:Ken'jai
1:-6203:-3955:0:w45:Riznek
1:-6226:-3835:0:f15:Brivelthwerp
1:-6226:-3971:0:r,u40:Synge
1:-624:-4204:2:c7/6:Shikrik
1:-625:-4210:2:c8/6:Mai'ah
1:-635:-4228:2:c3/6:Jen'shan
1:-639:-4230:2:c1/6:Frang
1:-6805:820:0:s:Squire Leoren Mal'derath
1:-6818:842:0:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177,g5140:Khur Hornstriker
1:-6840:735:0:m:Mailbox
1:-6856:708:0:f45,w45:Garon Hutchins
1:-6861:753:0:r:Vargus
1:-6868:730:0:i,f45,o40,u40,w45:Calandrath
1:-6886:-4842:0:o40,u40,w35:Jabbey
1:-6891:-4817:0:f45,w45:Gikkix
1:-7132:-3840:0:p202/300:Nixx Sprocketspring
1:-7141:-3720:0:r,u40:Blizrik Buckshot
1:-7150:-3724:0:r:Wrinkle Goodsteel
1:-7150:-3830:0:p202/300:Buzzek Bracketswing
1:-7154:-3830:0:m:Mailbox
1:-7159:-3842:0:i,f45,w45:Innkeeper Fizzgrimble
1:-7163:-3824:0:s:Laziphus
1:-7168:-3743:0:p186/300:Pikkle
1:-7168:-3850:0:f45,w45:Dirge Quikcleave
1:-7200:-3770:0:r:Krinkle Goodsteel
1:-7205:-3827:0:b:Gimblethorn
1:-7207:-3833:0:b:Qizzik
1:-7239:-3804:0:a:Auctioneer Beardo
1:-769:-4949:2:r,o10:Trayexir
1:-779:-4939:2:o1,u1,w1:K'waii
1:-787:-4904:2:f45:Hai'zan
1:-793:-4945:2:f1:Tai'tasi
1:-798:-4892:2:p171/150:Miao'zan
1:-810:-2035:0:p165/150:Waldor
1:-837:-3730:0:p202/300:Vazario Linkgrease
1:-838:-4894:2:p182/300:Mishiki
1:-839:-4940:2:c8/60:Un'Thuwa
1:-841:-3727:0:p202/150:Tinkerwiz
1:-914:-3729:0:b:Zikkel
1:-916:-3724:0:b:Fuzruckle
1:-920:-3684:0:r:Ironzar
1:-949:248:2:c8/60:Ursyn Ghull
1:-951:279:2:c8/60:Archmage Shymm
1:-956:252:2:c5/60,f45,w45:Miles Welsh
1:-971:-3738:0:f45:Kilxx
1:-973:-3635:0:r:Lizzarik
1:-981:270:2:c7/60:Tigor Skychaser
1:-981:287:2:c7/60:Beram Skychaser
1:-983:-3681:0:r:Grazlix
1:-985:-3676:0:r:Vexspindle
1:-994:249:2:c5/60:Father Cobb
1:-996:254:2:c8/60:Thurston Xane
1:-997:-1610:0:r:Pizznukle
1:-997:207:2:p129/300:Pand Stonebinder
1:-997:278:2:c7/60:Siln Skychaser
1:10055:2573:1:c4/60:Erion Shadewhisper
1:10067:2342:1:p171/225:Sylvanna Forestmoon
1:10069:2358:1:p171/300:Ainethil
1:1006:1005:2:o10,u10,w15:Grawnal
1:10078:2352:1:p171/150:Milla Fairancora
1:10080:2267:1:p197/225:Me'lynn
1:10081:2260:1:p393/300:Eladriel
1:10084:2253:1:p165/225:Faldron
1:10084:2547:1:c4/60:Syurna
1:10086:2256:1:p165/300:Telonis
1:10086:2425:1:f1,w1:Fyldan
1:10088:2419:1:p185/300:Alegorn
1:10089:2266:1:p197/150:Trianna
1:10091:2256:1:p165/150:Darianna
1:10091:2537:1:c4/60:Anishar
1:10099:2594:1:g5140:Kyrai
1:10122:2227:1:m:Mailbox
1:10126:2583:1:f45,w45:Dendrythis
1:10128:2225:1:i,f45,w45:Innkeeper Saelienne
1:10136:1671:1:p393/300:Radnaal Maneweaver
1:10146:2320:1:p333/225:Taladan
1:10148:2316:1:p333/150:Lalina Summermoon
1:10152:2391:1:p129/300:Dannelor
1:10153:1682:1:p165/150:Nadyia Maneweaver
1:10167:2523:1:s:Alassin
1:1016:988:2:f45:Krond
1:10171:2580:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Cyroen
1:10178:2511:1:c3/60:Jocaste
1:10179:2564:1:c11/60:Mathrengyl Bearwalker
1:10179:2584:1:c11/60:Fylerian Nightwing
1:10186:2570:1:c11/60:Denatharion
1:10187:2492:1:c3/60:Dorion
1:10200:2518:1:c3/60:Jeen'ra Nightrunner
1:10437:795:1:r,o10:Keina
1:10438:787:1:r:Janna Brightmoon
1:10443:784:1:f1,o1,u1,w1:Lyrai
1:10450:780:1:f45,w45:Dellylah
1:10458:828:1:c3/6:Ayanna Everstride
1:10459:802:1:c5/6:Shanda
1:10464:830:1:c11/6:Mardant Strongoak
1:10479:827:1:r:Andiss
1:1047:-2104:2:r:Kelm Hargunth
1:10485:825:1:r:Khardan Proudblade
1:10486:811:1:r:Freja Nightwing
1:10519:778:1:c4/6:Frahun Shadewhisper
1:1051:-2113:0:f45,w45:Hecht Copperpinch
1:10527:778:1:c1/6:Alyissia
1:1055:844:2:p333/300:Hgarth
1:10672:1945:1:p333/150:Alanna Raveneye
1:1232:403:0:r:Veenix
1:1450:-1846:1:r:Illiyana Moonblaze
1:1452:-4180:2:c5/60:Ur'kyo
1:1453:-4186:2:c5/60:X'yera
1:1461:-4182:2:c5/60:Zayus
1:1467:-4230:2:c8/60:Uthel'nay
1:1468:-4220:2:c8/60:Deino
1:1472:-4225:2:c8/60:Enyo
1:1474:-4219:2:c8/60:Pephredo
1:1483:-4160:2:p129/300:Arnok
1:1489:-1880:0:f45,w45:Gapp Jinglepocket
1:1521:-4356:2:f1,o40,u40,w35:Trak'gen
1:1522:-4353:2:f1:Shimra
1:1580:-4098:2:r:Ukra'nor
1:1584:-4473:2:r:Ollanus
1:1589:-4469:2:r:Morgum
1:1594:-4466:2:r:Sana
1:1608:184:0:r:Nizzik
1:1616:-4392:2:m:Mailbox
1:1619:-4307:2:f45:Olvia
1:16220:16273:0:m:Mailbox
1:1623:-4369:2:b:Soran
1:1627:-4376:2:b:Karus
1:1628:-4413:2:f35:Alowicious Czervik
1:1632:-4262:2:r:Sergeant Ba'sha
1:1632:-4382:2:b:Koma
1:1634:-4348:2:r:Urtharo
1:1634:-4439:2:i,f45,w45:Innkeeper Gryshka
1:1641:-4447:2:f45,w45:Barkeep Morag
1:1652:-4429:0:f35,w25:Kaymard Copperpinch
1:1658:-4427:0:f1:Penney Copperpinch
1:1658:-4433:2:f35:Rachelle Gothena
1:1660:-4391:2:f35:Alowicious Czervik
1:1668:-4464:2:a:Auctioneer Wabang
1:1687:-4465:2:a:Auctioneer Thathung
1:1693:-4412:2:r,u40:Kaja
1:1696:-4456:2:a:Auctioneer Grimful
1:1745:-4318:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Horthus
1:1750:-4321:2:r:Kareth
1:1763:-4296:2:c4/60:Ormok
1:1767:-4367:2:f45:Kor'jus
1:1769:-4486:2:p185/300:Zamja
1:1771:-4284:2:c4/60:Shenthul
1:1775:-4483:2:f45:Borstan
1:1779:-4488:2:f1,w1:Xen'to
1:1784:-4205:2:f45:Shan'ti
1:1792:-4279:2:c4/60:Gest
1:1802:-4562:2:r:Tor'phan
1:1807:-4573:2:p197/225:Magar
1:1811:-4271:2:g5140:Rekkul
1:1813:-4563:2:p197/150:Snang
1:1816:-4531:2:f1:Felika
1:1821:-4300:2:r:Katis
1:1824:-4303:2:r:Muragus
1:1835:-4363:2:c9/60:Mirket
1:1844:-4354:2:c9/60:Grol'dar
1:1847:-4326:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Hagrus
1:1849:-4360:2:c9/60:Zevrost
1:1849:-4569:2:p393/300:Thuwd
1:1855:-4568:2:p165/150:Kamari
1:1856:-4562:2:r:Handor
1:1861:-4562:2:p165/225:Karolek
1:1879:-4708:2:r:Kiro
1:1891:-4322:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Magenius
1:1892:-4327:2:o40,u40,w35:Asoran
1:1895:-4554:2:m:Mailbox
1:1905:-4461:2:p182/300:Jandi
1:1912:-4437:2:p333/225:Godan
1:1913:-4431:2:p333/150:Jhag
1:1914:-4776:2:o40:Jin'sora
1:1933:-4211:2:c7/60:Sian'tsu
1:1934:-4225:2:c7/60:Kardris Dreamseeker
1:1938:-4223:2:c7/60:Sagorne Creststrider
1:1965:-4478:2:p171/225:Yelmak
1:1966:-4463:2:p171/150:Whuut
1:1971:-4808:2:c1/60:Sorek
1:1980:-4800:2:c1/60:Grezz Ragefist
1:1998:-4808:2:c1/60:Zel'mak
1:2001:-4660:2:p356/300:Lumak
1:2002:-4797:2:f45,w45:Deze Snowbane
1:2030:-4706:2:p186/300:Makaru
1:2036:-4746:2:p202/225:Nogg
1:2038:-4749:2:p202/300:Roxxik
1:203:1179:1:r:Maxton Strang
1:2048:-4746:2:p202/150:Thund
1:2050:-4839:2:r:Sumi
1:2052:-4813:2:p164/150:Ug'thok
1:2053:-4839:2:r:Tumi
1:2056:-4797:2:p164/225:Snarl
1:2059:-4836:2:p164/300:Saru Steelfury
1:2061:-1191:1:c3/60:Danlaar Nightstride
1:2085:-4624:2:c3/60:Xor'juul
1:2086:-1182:1:p393/300:Jayla
1:2087:-1199:1:r,o10:Bhaldaran Ravenshade
1:2091:-1223:1:p182/300:Cylania Rootstalker
1:2093:-1232:1:p171/225:Kylanna
1:2097:-4825:2:r:Shoma
1:2097:-4835:2:r:Galthuk
1:2099:-4819:2:r,o10:Zendo'jian
1:2099:-4823:2:r:Koru
1:2101:-4607:2:c3/60:Ormak Grimshot
1:2107:-4634:2:c3/60:Sian'dur
1:2111:-1184:1:f45:Ulthaan
1:2133:-4667:2:s:Xon'cha
1:217:1283:1:s:Shelgrayn
1:2327:-2531:2:s:Qeeju
1:2333:-2546:2:m:Mailbox
1:2342:-2567:2:i,f45,w45:Innkeeper Kaylisk
1:2355:-2541:2:r,o40,u25:Burkrum
1:2373:661:1:c3/60:Alenndaar Lapidaar
1:243:1239:1:o40,u40,w35:Christi Galvanis
1:248:1292:1:m:Mailbox
1:255:1258:1:f45,w45:Janet Hommers
1:256:1254:1:i,f45,w45:Innkeeper Lyshaerya
1:2670:-375:1:p165/225:Aayndia Floralwind
1:2672:-364:1:r:Xai'ander
1:2677:1508:1:r:Illyanie
1:2682:1487:1:m:Mailbox
1:268:-4711:2:c4/60:Kaplak
1:2690:1516:1:r:Illyanie
1:2691:-3886:1:r,o40:Brinna Valanaar
1:2716:1513:1:f45,o10,u10,w15:Chylina
1:2718:-310:1:o25,u25,w15:Haljan Oakheart
1:2730:1498:1:i,f45,w45:Innkeeper Faralia
1:2737:-405:1:s:Maluressian
1:2742:-395:1:m:Mailbox
1:2752:-412:1:f45,w45:Maliynn
1:2755:-292:1:r:Tandaan Lightmane
1:2755:-442:1:f45,w45:Nantar
1:275:-4704:2:c3/60:Thotar
1:2770:-288:1:r:Aeolynn
1:2772:-404:1:g5140:Fahran Silentblade
1:2781:-433:1:i,f45,w45:Innkeeper Kimlya
1:2810:-317:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Llana
1:295:-4831:2:c5/60:Tai'jin
1:306:-4666:2:f45,w45:Grimtak
1:307:-4840:2:c7/60:Swart
1:311:-4828:2:c1/60:Tarshaw Jaggedscar
1:3130:-5183:1:p165/300:Peter Galen
1:322:-4707:2:m:Mailbox
1:322:-4838:2:o1,u1,w1:Jark
1:329:-4764:2:f1:Flakk
1:330:-4827:2:p129/300:Rawrk
1:333:-4712:2:s:Shoja'my
1:3362:1025:2:f45:Wik'Tar
1:3379:1076:2:p356/300:Kil'Hiwana
1:340:-4686:2:i,f45,w45:Innkeeper Grosk
1:356:-4838:2:c9/60:Dhugru Gorelust
1:3580:-4383:2:i,f45,w45:Kurll
1:358:-4707:2:r:Wuark
1:3614:-4404:2:r:Gruul Darkblade
1:362:-4764:2:r,o10:Ghrawt
1:367:-4702:2:p186/300:Krunn
1:368:-4771:2:r:Cutac
1:370:-4722:2:p202/150:Mukdrak
1:373:-4714:2:p164/150:Dwukk
1:382:-4713:2:r:Uhgar
1:4823:-4496:0:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Vi'el
1:4987:80:1:f45,w45:Tiyani
1:5093:-356:2:o40,u40,w35:Bale
1:5096:-360:2:r:Altsoba Ragetotem
1:5104:-361:2:m:Mailbox
1:5873:520:1:f45:Heldan Galesong
1:6145:-1947:1:r:Mylini Frostmoon
1:6150:-1942:1:f45,o40,u40,w45:Malygen
1:6193:-1919:1:c11/60:Golhine the Hooded
1:6229:-1917:1:c3/60:Kaerbrus
1:6386:524:1:f45,w45:Kyndri
1:6400:492:1:s:Jaelysia
1:6400:533:1:f45:Laird
1:6407:515:1:i,f45,w45:Innkeeper Shaussiy
1:6416:529:1:w45:Taldan
1:6424:497:1:m:Mailbox
1:6429:510:1:f45,w45:Allyndia
1:6528:515:1:r:Harlon Thornguard
1:6534:518:1:r:Mavralyn
1:6538:433:1:p202/150:Jenna Lemkenilli
1:6538:443:1:r:Elisa Steelhand
1:6543:436:1:p186/300:Kurdram Stonehammer
1:6546:440:1:p164/150:Delfrum Flintbeard
1:6564:437:1:p197/150:Grondal Moonbreeze
1:6565:489:1:o10,u10,w5:Dalmond
1:6572:481:1:r:Naram Longclaw
1:6680:-4671:0:f45,w45:Himmik
1:6695:-4673:0:i,f45,w45:Innkeeper Vizzie
1:6705:-4667:0:m:Mailbox
1:6733:-4699:0:r,u40:Wixxrak
1:6739:-4604:0:s:Azzleby
1:6741:-4692:0:r:Nixxrak
1:6743:-4695:0:r:Blixxrak
1:6772:-4680:0:a:Auctioneer Grizzlin
1:6783:-4680:0:b:Izzy Coppergrab
1:7074:-3970:1:o40,u40,w35:Natheril Raincaller
1:7147:-4006:1:f45,w45:Lyranne Feathersong
1:7769:-2430:0:p182/300:Malvor
1:7834:-2613:0:r,o25:Narianna
1:7840:-2563:0:r:Meliri
1:7867:-2594:0:c11/60:Loganaar
1:787:-1815:2:r:Vrang Wildgore
1:7889:-2509:0:f45,w45:Dargon
1:7957:-2424:0:o40,u40,w35:Daeolyn Summerleaf
1:7970:-2409:0:f45,w45:My'lanna
1:7985:-2581:0:r:Geenia Sunshadow
1:8031:-2688:0:r:Kharedon
1:8658:970:1:p356/300:Androl Oakhand
1:894:928:2:i,f45,w45:Innkeeper Jayka
1:911:921:2:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Jeeda
1:918:905:2:s:Gereck
1:926:901:2:m:Mailbox
1:9611:2344:1:r:Andrus
1:9612:2511:1:c5/60:Lariia
1:9654:2537:1:c5/60:Jandria
1:9659:2509:1:f45,w45:Elissa Dumas
1:9665:2520:1:c5/60:Priestess Alathea
1:9667:2533:1:c5/60:Astarii Starseeker
1:9670:2378:1:r:Cyridan
1:9695:2334:1:r:Melea
1:9700:2336:1:r:Caynrus
1:9714:2526:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Alaindia
1:9727:2296:1:r:Vinasia
1:9730:2297:1:r:Ealyshia Dewwhisper
1:9733:2255:1:f45,w45:Jaeana
1:9742:966:1:c11/60:Kal
1:9746:2623:1:g17020,g17021,g17026,g17028,g17029,g17030,g17031,g17033,g21177:Alaindia
1:9751:906:1:p185/300:Zarrin
1:9752:903:1:f1,w1:Nyoma
1:9758:2431:1:p182/300:Firodren Mooncaller
1:9768:880:1:p171/150:Cyndra Kindwhisper
1:9771:2269:1:r,o40:Landria
1:9773:876:1:p182/300:Malorne Bladeleaf
1:9790:944:1:c4/60:Jannok Breezesong
1:9802:983:1:i,f45,w45:Innkeeper Keldamyr
1:9808:931:1:s:Seriadne
1:9809:946:1:r:Sinda
1:9810:2248:1:r:Mythidan
1:9812:929:1:c3/60:Dazalar
1:9812:948:1:r:Shalomon
1:9813:2250:1:r:Kieran
1:9816:949:1:r:Meri Ironweave
1:9817:2247:1:r:Merelyssa
1:9821:2259:1:r:Glorandiir
1:9822:952:1:c1/60:Kyra Windblade
1:9822:969:1:r,o10:Jeena Featherbow
1:9833:2436:1:f35:Talaelar
1:9838:2432:1:p356/300:Astaia
1:9848:957:1:m:Mailbox
1:9857:2343:1:a:Auctioneer Golothas
1:9860:2332:1:a:Auctioneer Silva'las
1:9865:2253:1:o40,u40,w35:Ellandrieth
1:9868:2350:1:a:Auctioneer Cazarez
1:9873:2342:1:a:Auctioneer Tolon
1:9890:995:1:f45,w45:Danlyia
1:9892:1000:1:f1:Narret Shadowgrove
1:9892:988:1:o1,u1,w1:Aldia
1:9903:1000:1:p129/300:Byancie
1:9905:985:1:c5/60:Laurna Morninglight
1:9911:2311:1:r:Cylania
1:9918:2190:1:o40,u40,w35:Mydrannul
1:9921:2204:1:f45,w45:Fyrenna
1:9924:2316:1:r,o10:Ariyell Skyshadow
1:992:1031:2:r,o10:Borand
1:9939:2522:1:b:Idriana
1:9940:2285:1:c1/60:Sildanair
1:9942:2519:1:b:Garryeth
1:9943:2498:1:m:Mailbox
1:9945:2518:1:b:Lairn
1:9989:2315:1:c1/60:Darnath Bladesinger
1:9992:2317:1:c1/60:Arias'ta Bladesinger
]]
