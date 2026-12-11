import SwiftUI
import UIKit
struct Exercise: Identifiable { var id: String { name }; let name: String; let sets: Int; let low: Int; let high: Int }
let workouts: [[Exercise]] = [
[.init(name:"Incline dumbbell press",sets:4,low:6,high:10),.init(name:"Bench press",sets:3,low:6,high:8),.init(name:"Shoulder press",sets:3,low:8,high:10),.init(name:"Cable lateral raise",sets:4,low:12,high:20),.init(name:"Cable fly",sets:3,low:12,high:15),.init(name:"Overhead triceps extension",sets:3,low:10,high:15)],
[.init(name:"Pull-ups",sets:4,low:6,high:10),.init(name:"Chest supported row",sets:4,low:8,high:12),.init(name:"Lat pulldown",sets:3,low:10,high:12),.init(name:"Reverse pec deck",sets:3,low:12,high:20),.init(name:"Incline curl",sets:3,low:10,high:12),.init(name:"Hammer curl",sets:2,low:10,high:12),.init(name:"Hanging leg raise",sets:3,low:10,high:15)],
[.init(name:"Squat",sets:4,low:6,high:10),.init(name:"Romanian deadlift",sets:4,low:8,high:10),.init(name:"Bulgarian split squat",sets:3,low:8,high:12),.init(name:"Leg curl",sets:3,low:10,high:15),.init(name:"Calf raise",sets:3,low:12,high:20),.init(name:"Cable crunch",sets:3,low:12,high:15),.init(name:"Ab wheel",sets:3,low:8,high:12)],
[.init(name:"Incline dumbbell press",sets:3,low:8,high:12),.init(name:"Pull-ups",sets:3,low:8,high:12),.init(name:"Dips",sets:3,low:8,high:12),.init(name:"Cable row",sets:3,low:10,high:12),.init(name:"Cable lateral raise",sets:4,low:12,high:20),.init(name:"Reverse pec deck",sets:3,low:12,high:20),.init(name:"Overhead triceps extension",sets:3,low:10,high:15),.init(name:"EZ curl",sets:2,low:10,high:12)]]
struct Entry: Codable { var kg=""; var reps=""; var rir=""; var done=false }
struct CheckIn: Codable, Identifiable { var id=UUID(); var date=Date(); var weight:String; var sleep:String; var waist:String }

import UserNotifications
import VisionKit
import Vision
import Charts
import PhotosUI
import UniformTypeIdentifiers
let gold = Color(red:0.85,green:0.70,blue:0.44)
let names = ["PUSH", "PULL", "LEGS", "DALTON"]
let subtitles = ["Pectoraux · Épaules · Triceps", "Dos · Biceps · Abdos", "Jambes · Abdos", "Force fonctionnelle · Cardio"]
struct FoodLog: Codable { var kcal = ""; var protein = ""; var carbs = ""; var fat = "" }
struct Backup: Codable { var extra: V3Data? = nil; var recovery: [String: RecoveryNote]? = nil; var equipment: [String:String]? = nil; var photos: [String:Data]? = nil; var conditioning: [String:String]? = nil; var entries:[String:Entry]; var checkins:[CheckIn]; var food:[String:FoodLog]; var week:Int; var day:Int }
struct BackupFile: FileDocument {
 static var readableContentTypes:[UTType] { [.json] }
 var data:Data
 init(data:Data){self.data=data}
 init(configuration:ReadConfiguration)throws { data=configuration.file.regularFileContents ?? Data() }
 func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper { FileWrapper(regularFileWithContents:data) }
}
struct Point: Identifiable { var id:Int; var value:Double }
@main struct RoadHouseApp: App { var body:some Scene { WindowGroup { MainView().preferredColorScheme(.dark).tint(gold) } } }
struct MainView:View {
 @AppStorage("rhV4Recovery") var recoveryRaw=Data()
 @AppStorage("rhV4Equipment") var equipmentRaw=Data()
 @State var recovery:[String:RecoveryNote]=[:]; @State var equipment:[String:String]=[:]
 @State var painZone="Aucune"; @State var painScore=0; @State var painExercise=""; @State var painNotes=""; @State var energy=3; @State var recoverySheet=false; @State var cooldownSheet=false; @State var cooldownItems:[String]=[]; @State var cooldownDone:Set<String>=[]; @State var cooldownEnd:Date?; @State var cooldownCurrent=""; @State var recoveryOnly=false; @AppStorage("rhV4Conditioning") var conditioningRaw=Data(); @State var conditioning:[String:String]=[:]
 @State var searchFood=""; @State var grams="100"; @State var chosenFood:CatalogFood?; @State var barcode=""; @State var scanSheet=false; @State var lookupBusy=false
 @AppStorage("roadHouseV3") var extraRaw=Data()
 @State var extra=V3Data(); @State var foodName=""; @State var foodK=""; @State var foodP=""; @State var foodC=""; @State var foodF=""; @State var portions="1"; @State var mealName=""; @State var measureDraft:[String:String]=[:]; @State var confirmFinish=false

 @AppStorage("entries") var raw=Data(); @AppStorage("checkins") var checkRaw=Data(); @AppStorage("week") var week=1; @AppStorage("day") var day=0
 @AppStorage("foodV2") var foodRaw=Data(); @AppStorage("autoRestV2") var autoRest=true
 @State var logs:[String:Entry]=[:]; @State var checks:[CheckIn]=[]; @State var food:[String:FoodLog]=[:]
 @State var weight=""; @State var sleep=""; @State var waist=""; @State var tab=0; @State var expanded:Set<String>=[]
 @State var deadline:Date?; @State var now=Date(); @State var loaded=false; @State var message=""; @State var showMessage=false
 @State var exporting=false; @State var importing=false; @State var backup=BackupFile(data:Data()); @State var selectedPhoto:PhotosPickerItem?; @State var pose="Face"; @State var photos:[URL]=[]; @State var chartDay=0; @State var chartExercise=0
 @FocusState var editing:Bool
 let clock=Timer.publish(every:1,on:.main,in:.common).autoconnect()
 var today:String { Date().formatted(.iso8601.year().month().day().dateSeparator(.dash)) }
 var remaining:Int { max(0,Int(ceil(deadline?.timeIntervalSince(now) ?? 0))) }
 func number(_ s:String)->Double? { Double(s.replacingOccurrences(of:",",with:".")) }
 func key(_ e:Exercise,_ s:Int,_ w:Int?=nil,_ d:Int?=nil)->String { "\(w ?? week)|\(d ?? day)|\(e.name)|\(s)" }
 func save(){ if let data=try? JSONEncoder().encode(logs){raw=data} }
 func saveChecks(){if let data=try? JSONEncoder().encode(checks){checkRaw=data}}
 func saveFood(){if let data=try? JSONEncoder().encode(food){foodRaw=data}}
 func alert(_ s:String){message=s;showMessage=true}
 func field(_ k:String,_ p:WritableKeyPath<Entry,String>)->Binding<String>{ Binding(get:{logs[k,default:Entry()][keyPath:p]},set:{v in var x=logs[k,default:Entry()];guard x[keyPath:p] != v else{return};x[keyPath:p]=v;x.done=false;logs[k]=x;save()}) }
 func foodField(_ p:WritableKeyPath<FoodLog,String>)->Binding<String>{Binding(get:{food[today,default:FoodLog()][keyPath:p]},set:{v in var x=food[today,default:FoodLog()];x[keyPath:p]=v;food[today]=x;saveFood()})}
 func previousWeek(_ e:Exercise)->Int? { guard week>1 else{return nil};return (1..<week).reversed().first{w in equipment[slot(w,day)+"|"+e.name] == equipment[slot(week,day)+"|"+e.name] && !extra.deload.contains(w) && (0..<e.sets).contains{logs[key(e,$0,w)]?.done == true}} }
 func previous(_ e:Exercise,_ s:Int)->Entry? {guard let w=previousWeek(e),let x=logs[key(e,s,w)],x.done else{return nil};return x}
 func advice(_ e:Exercise)->String {
 if painWarning(e){return "Douleur signalée : ne progresse pas sur ce mouvement. Évite toute amplitude douloureuse ; si la douleur persiste, fais-la évaluer."}
 
 let p=(0..<e.sets).compactMap{previous(e,$0)}; guard let last=p.first, let kg=number(last.kg),kg.isFinite else{return "Charge de référence : garde 2 répétitions en réserve."}
 if unitFor(e)=="m" || e.name=="TRX row"{return "Conserve une distance et une technique comparables. Progresse graduellement, sans douleur."}
 if extra.deload.contains(week){return "Récupération : vise environ \(fmt(kg*0.85)) kg et 3–4 RIR."}
 let same=p.allSatisfy{number($0.kg)==kg}; let ready=p.count==e.sets && same && p.allSatisfy{(Int($0.reps) ?? 0)>=e.high && (Int($0.rir) ?? 0)>=1}
 if ready && kg>0 {let step = min(kg*0.05, e.name.lowercased().contains("dumbbell") ? 2.0 : 2.5); return "Vise \(fmt(kg+step)) kg si disponible et technique stable ; sinon conserve \(fmt(kg)) kg."}
 if ready {return "Poids du corps maîtrisé : envisage +2,5 kg si adapté, sinon conserve la charge."}
 if p.contains(where:{(Int($0.reps) ?? e.low)<e.low}){return "Vise \(fmt(kg*0.95))–\(fmt(kg)) kg selon la forme."}
 return "Conserve \(fmt(kg)) kg (ou les charges précédentes si différentes) et vise +1 rep au total."
 }
 func doneCount(_ w:Int,_ d:Int)->Int {active(w,d).reduce(0){n,e in n+(0..<e.sets).filter{logs[key(e,$0,w,d)]?.done == true}.count}}
 func total(_ d:Int,_ w:Int?=nil)->Int{active(w ?? week,d).reduce(0){$0+$1.sets}}
 func completed(_ w:Int,_ d:Int)->Bool{extra.finished[slot(w,d)] != nil || doneCount(w,d)==total(d,w)}
 var completedSessions:Int{(1...24).reduce(0){n,w in n+(0..<4).filter{completed(w,$0)}.count}}
 func startRest(_ seconds:Int){now=Date();deadline=now.addingTimeInterval(Double(seconds)); if seconds>0{scheduleRest(seconds)}else{UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["rh-rest"])}}
 func toggle(_ e:Exercise,_ s:Int){let k=key(e,s);var x=logs[k,default:Entry()];if !x.done {guard let r=Int(x.reps),r>0,let kg=number(x.kg),kg>=0,kg.isFinite,let rir=Int(x.rir),(0...10).contains(rir) else{alert("Renseigne kg (0 au poids du corps), reps et RIR (0–10).");return}};x.done.toggle();logs[k]=x;save();editing=false;if x.done{UIImpactFeedbackGenerator(style:.light).impactOccurred();if autoRest{startRest(restFor(e))}}}
 func prefill(_ e:Exercise){for s in 0..<e.sets{let k=key(e,s);if logs[k]==nil,let p=previous(e,s){logs[k]=Entry(kg:p.kg,reps:p.reps,rir:"",done:false)}};save()}
 var report:String{var lines=["PROJECT ROAD HOUSE — V4", "Séances terminées : \(completedSessions)/96"];for w in 1...24{for d in 0..<4{for e in active(w,d){for s in 0..<e.sets{if let x=logs[key(e,s,w,d)],x.done{lines.append("S\(w) J\(d+1) \(e.name) série \(s+1): \(x.kg) kg × \(x.reps) \(unitFor(e)), RIR \(x.rir)")}}}}};for c in checks{lines.append("\(c.date.formatted(date:.abbreviated,time:.omitted)): \(c.weight) kg, sommeil \(c.sleep) h, taille \(c.waist) cm")};for k in food.keys.sorted(){if let f=food[k]{lines.append("\(k): \(f.kcal) kcal, P \(f.protein), G \(f.carbs), L \(f.fat)")}};lines.append(extraReport);for k in conditioning.keys.sorted(){lines.append("Cardio \(k) : \(conditioning[k] ?? "")")};for k in recovery.keys.sorted(){if let r=recovery[k]{lines.append("Bilan \(k) : \(r.zone), \(r.score)/10, \(r.exercise), énergie \(r.energy)/5, \(r.notes)")}};for k in equipment.keys.sorted(){lines.append("Matériel \(k) : \(equipment[k] ?? "")")};return lines.joined(separator:"\n")}
 func metric(_ title:String,_ value:String)->some View{VStack(alignment:.leading,spacing:5){Text(title).font(.caption).foregroundStyle(.secondary);Text(value).font(.title2.bold()).foregroundStyle(gold)}.frame(maxWidth:.infinity,alignment:.leading)}
 func panel<V:View>(@ViewBuilder _ content:()->V)->some View{VStack(alignment:.leading,spacing:12,content:content).padding(16).frame(maxWidth:.infinity,alignment:.leading).background(Color(white:0.10),in:RoundedRectangle(cornerRadius:18))}
 var home:some View{ScrollView{VStack(alignment:.leading,spacing:18){Text("PROJECT / 24 WEEK TRANSFORMATION").font(.caption.bold()).tracking(2).foregroundStyle(gold);Text("ROAD HOUSE").font(.system(size:34,weight:.black,design:.default)).lineSpacing(-12);Text("DISCIPLINE · STRENGTH · RESILIENCE").font(.caption2).tracking(2).foregroundStyle(.secondary);panel{HStack{metric("Actuel",checks.last.map{$0.weight+" kg"} ?? "67 kg");metric("Cible","71 kg");metric("Semaine","\(week)/24")};ProgressView(value:Double(completedSessions),total:96);Text("\(completedSessions) / 96 séances terminées").font(.caption)};panel{Text("SÉANCE SÉLECTIONNÉE").font(.caption.bold()).foregroundStyle(gold);Text(names[day]).font(.largeTitle.bold());Text(subtitles[day]);Text("\(active(week,day).count) exercices · \(doneCount(week,day))/\(total(day)) séries").foregroundStyle(.secondary);Button{tab=1}label:{Text("START WORKOUT").font(.headline).frame(maxWidth:.infinity).padding(6)}.buttonStyle(.borderedProminent).foregroundStyle(.black)};panel{Text("OBJECTIF · 10 JUIN 2027").font(.caption.bold()).foregroundStyle(gold);Text("Construire du muscle, conserver ta définition.");Text("2 600 kcal · 140 g de protéines").foregroundStyle(.secondary)};calendarPanel;panel{Text("Cette semaine").font(.headline);ForEach(0..<4){d in HStack{Image(systemName:completed(week,d) ? "checkmark.circle.fill":"circle").foregroundStyle(gold);Text(names[d]);Spacer();Text("\(doneCount(week,d))/\(total(d))").foregroundStyle(.secondary)}}}}.padding()}.navigationTitle("Road House").navigationBarTitleDisplayMode(.inline)}
 var training:some View{ScrollView{VStack(spacing:14){panel{Stepper("Semaine \(week)/24",value:$week,in:1...24);Picker("Séance",selection:$day){ForEach(0..<4){Text("J\($0+1)").tag($0)}}.pickerStyle(.segmented);Text(names[day]).font(.largeTitle.bold());Text(subtitles[day]).foregroundStyle(.secondary);ProgressView(value:Double(doneCount(week,day)),total:Double(total(day)));Text("\(doneCount(week,day))/\(total(day)) séries").font(.caption);Toggle("Repos automatique",isOn:$autoRest)};deloadPanel;ForEach(active(week,day)){e in exerciseCard(e)};if day==3{daltonConditioning};Button("Terminer la séance"){openRecovery()}.buttonStyle(.borderedProminent).disabled(doneCount(week,day)==0 || extra.finished[slot(week,day)] != nil);Button("Séance suivante"){advance()}.disabled(!completed(week,day));if extra.finished[slot(week,day)] != nil{Button("Rouvrir la séance"){extra.finished.removeValue(forKey:slot(week,day));saveExtra()}}}.padding()}.safeAreaInset(edge:.bottom){HStack{Image(systemName:"timer");Text(String(format:"%02d:%02d",remaining/60,remaining%60)).monospacedDigit().font(.title2.bold());Spacer();Button("−30 s"){startRest(max(0,remaining-30))}.disabled(remaining==0);Button("+30 s"){startRest(remaining+30)}.disabled(remaining==0);Button{deadline=nil;UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["rh-rest"])}label:{Image(systemName:"xmark")}}.padding().background(.ultraThinMaterial)}.scrollDismissesKeyboard(.never).navigationTitle("Training")}
 func exerciseCard(_ e:Exercise)->some View{panel{Button{if expanded.contains(e.name){expanded.remove(e.name)}else{expanded.insert(e.name);prefill(e)}}label:{HStack{Image(systemName:exerciseIcon(e)).font(.title2).foregroundStyle(gold).frame(width:42,height:42).background(gold.opacity(0.10),in:RoundedRectangle(cornerRadius:10));VStack(alignment:.leading){Text(e.name).font(.headline).foregroundStyle(.primary);Text("\(e.sets) × \(e.low)–\(e.high) \(unitFor(e)) · \(restFor(e)) s").font(.caption).foregroundStyle(.secondary)};Spacer();Text("\((0..<e.sets).filter{logs[key(e,$0)]?.done == true}.count)/\(e.sets)").font(.caption);Image(systemName:expanded.contains(e.name) ? "chevron.up":"chevron.down")}}.buttonStyle(.plain);if expanded.contains(e.name){Text(frenchName(e)).font(.subheadline);if ["Bench press","Incline dumbbell press","Dips","Cable fly"].contains(e.name){Text("Amplitude indolore : évite la descente profonde si l’épaule est sensible.").font(.caption).foregroundStyle(.orange)};DisclosureGroup("Technique et RIR"){Text(technique(e)).font(.caption);Text("RIR : répétitions encore possibles avec une bonne technique.").font(.caption)};Button("Signaler une douleur"){openRecovery(true);painExercise=e.name}.font(.caption);equipmentMenu(e);Text(advice(e)).font(.footnote).foregroundStyle(gold);replacementMenu(e);HStack{Text("Set").frame(width:24);Text("Préc.").frame(width:60);Text("kg").frame(maxWidth:.infinity);Text("Reps").frame(maxWidth:.infinity);Text("RIR").frame(maxWidth:.infinity);Image(systemName:"checkmark").frame(width:28)}.font(.caption2).foregroundStyle(.secondary);ForEach(0..<e.sets,id:\.self){s in setRow(e,s)};Text("kg par haltère si applicable ; 0 au poids du corps. RIR = répétitions en réserve (pour les distances : marge d’effort estimée).").font(.caption2).foregroundStyle(.secondary)}}}
 func setRow(_ e:Exercise,_ s:Int)->some View{let k=key(e,s);return HStack(spacing:5){Text("\(s+1)").frame(width:24);Text(previous(e,s).map{"\($0.kg)×\($0.reps)"} ?? "—").font(.caption2).frame(width:60);TextField("kg",text:field(k,\Entry.kg)).keyboardType(.decimalPad).textFieldStyle(.roundedBorder).focused($editing);TextField(unitFor(e),text:field(k,\Entry.reps)).keyboardType(.numberPad).textFieldStyle(.roundedBorder).focused($editing);TextField("RIR",text:field(k,\Entry.rir)).keyboardType(.numberPad).textFieldStyle(.roundedBorder).focused($editing);Button{toggle(e,s)}label:{Image(systemName:logs[k]?.done == true ? "checkmark.circle.fill":"circle").font(.title2).foregroundStyle(logs[k]?.done == true ? Color.green:gold)}.frame(width:44,height:44).contentShape(Rectangle()).buttonStyle(.borderless)}}
 var nutrition:some View{ScrollView{VStack(spacing:15){panel{Text("OBJECTIFS DU JOUR").font(.caption.bold()).foregroundStyle(gold);Text("2 600 kcal").font(.largeTitle.bold());macro("Calories",2600,foodField(\FoodLog.kcal));macro("Protéines (g)",140,foodField(\FoodLog.protein));macro("Glucides (g)",330,foodField(\FoodLog.carbs));macro("Lipides (g)",80,foodField(\FoodLog.fat));Text("Saisie des totaux quotidiens · enregistrés automatiquement").font(.caption).foregroundStyle(.secondary)};catalogPanel;journalPanel;panel{Text("Historique nutrition").font(.headline);ForEach(food.keys.sorted().reversed(),id:\.self){k in Text("\(k) · \(food[k]?.kcal ?? "") kcal · P \(food[k]?.protein ?? "") g").font(.footnote)}}}.padding()}.navigationTitle("Nutrition")}
 func macro(_ name:String,_ goal:Int,_ binding:Binding<String>)->some View{VStack(alignment:.leading){HStack{Text(name);Spacer();TextField("0",text:binding).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width:65).focused($editing);Text("/ \(goal)").foregroundStyle(.secondary)};ProgressView(value:min(1,max(0,((number(binding.wrappedValue).flatMap{$0.isFinite ? $0:nil}) ?? 0)/Double(goal))))}}
 var points:[Point]{let list=baseWorkout(week,chartDay);let e=list[min(chartExercise,list.count-1)];return (1...24).compactMap{w in let v=(0..<e.sets).compactMap{s->Double? in guard let x=logs[key(e,s,w,chartDay)],x.done else{return nil};return number(x.kg)}.max();return v.map{Point(id:w,value:$0)}}}
 var progress:some View{ScrollView{VStack(spacing:16){panel{Text("Bilan physique").font(.headline);TextField("Poids (kg)",text:$weight).keyboardType(.decimalPad).focused($editing);TextField("Sommeil (h)",text:$sleep).keyboardType(.decimalPad).focused($editing);TextField("Tour de taille (cm)",text:$waist).keyboardType(.decimalPad).focused($editing);Button("Enregistrer"){guard let w=number(weight),w>0,w.isFinite else{alert("Renseigne un poids valide.");return};checks.append(CheckIn(weight:weight,sleep:sleep,waist:waist));saveChecks();weight="";sleep="";waist="";editing=false}.buttonStyle(.borderedProminent)};panel{Text("Évolution du poids").font(.headline);if checks.isEmpty{Text("Aucun bilan enregistré.").foregroundStyle(.secondary)}else{Chart{ForEach(checks){c in if let v=number(c.weight),v.isFinite{LineMark(x:.value("Date",c.date),y:.value("kg",v));PointMark(x:.value("Date",c.date),y:.value("kg",v))}}}.foregroundStyle(gold).frame(height:160)}};panel{Text("Progression des charges").font(.headline);Picker("Séance",selection:$chartDay){ForEach(0..<4){Text(names[$0]).tag($0)}}.onChange(of:chartDay){_ in chartExercise=0};Picker("Exercice",selection:$chartExercise){ForEach(baseWorkout(week,chartDay).indices,id:\.self){i in Text(baseWorkout(week,chartDay)[i].name).tag(i)}};if points.isEmpty{Text("Pas encore de séries enregistrées.").foregroundStyle(.secondary)}else{Chart(points){p in LineMark(x:.value("Semaine",p.id),y:.value("kg",p.value));PointMark(x:.value("Semaine",p.id),y:.value("kg",p.value))}.foregroundStyle(gold).frame(height:160);Text("Record de charge : \(points.map(\.value).max() ?? 0,specifier:"%.1f") kg").font(.caption)}};panel{Text("Historique des séances").font(.headline);ForEach((1...24).reversed(),id:\.self){w in if (0..<4).contains(where:{doneCount(w,$0)>0}){ForEach(0..<4){d in if doneCount(w,d)>0{Button{week=w;day=d;expanded=[];tab=1}label:{HStack{Text("S\(w) · \(names[d])");Spacer();Text("\(doneCount(w,d))/\(total(d,w))");Image(systemName:"chevron.right")}}}}}}};measurementPanel;photoPanel;comparisonPanel}.padding()}.navigationTitle("Progression")}
 var photoFolder:URL{FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("RoadHousePhotos",isDirectory:true)}
 func loadPhotos(){photos=((try? FileManager.default.contentsOfDirectory(at:photoFolder,includingPropertiesForKeys:nil)) ?? []).filter{$0.pathExtension=="jpg"}.sorted{$0.lastPathComponent>$1.lastPathComponent}}
 var photoPanel:some View{panel{Text("Photos de transformation").font(.headline);Picker("Pose",selection:$pose){ForEach(["Face","Profil","Dos"],id:\.self){Text($0)}}.pickerStyle(.segmented);PhotosPicker(selection:$selectedPhoto,matching:.images){Label("Ajouter une photo",systemImage:"camera")};Text("Photos privées sur cet iPhone. Incluses dans les nouveaux exports JSON. Garde ces fichiers privés.").font(.caption).foregroundStyle(.secondary);ScrollView(.horizontal){HStack{ForEach(photos,id:\.self){url in VStack{if let img=UIImage(contentsOfFile:url.path){Image(uiImage:img).resizable().scaledToFit().frame(width:110,height:145)};Text(url.deletingPathExtension().lastPathComponent.prefix(16)).font(.caption2)}}}}}.onChange(of:selectedPhoto){item in guard let item=item else{return};let chosen=pose;Task{do{guard let data=try await item.loadTransferable(type:Data.self),let img=UIImage(data:data),let jpg=img.jpegData(compressionQuality:0.8) else{alert("Photo illisible.");return};try FileManager.default.createDirectory(at:photoFolder,withIntermediateDirectories:true);let url=photoFolder.appendingPathComponent("\(today)-\(chosen)-\(UUID().uuidString).jpg");try jpg.write(to:url,options:.atomic);loadPhotos();selectedPhoto=nil}catch{alert(error.localizedDescription)}}}}
 var coach:some View{ScrollView{VStack(spacing:16){panel{Text("ROAD HOUSE COACH").font(.title2.bold()).foregroundStyle(gold);Text("Recommandations locales · sans abonnement IA").font(.caption);ForEach(active(week,day)){e in Text(e.name).font(.headline);Text(advice(e)).font(.footnote).foregroundStyle(.secondary)}};stagnationPanel;recoveryHistory;panel{Text("Récupération et nutrition").font(.headline);if let c=checks.last,let h=number(c.sleep),h<7{Text("Dernier sommeil inférieur à 7 h : privilégie la récupération et évite de forcer la progression.")};Text("Vise une prise de poids lente. Compare les moyennes de poids sur deux semaines avant d’ajuster les calories.")};panel{Text("Exporter pour ChatGPT").font(.headline);ShareLink(item:report){Label("Partager le rapport",systemImage:"square.and.arrow.up")};Button{UIPasteboard.general.string=report;alert("Rapport copié. Colle-le dans ChatGPT.")}label:{Label("Copier le rapport",systemImage:"doc.on.doc")}};panel{Text("Sauvegarde des données").font(.headline);Button("Exporter JSON"){do{backup=BackupFile(data:try JSONEncoder().encode(Backup(extra:extra,recovery:recovery,equipment:equipment,photos:photoBackup(),conditioning:conditioning,entries:logs,checkins:checks,food:food,week:week,day:day)));exporting=true}catch{alert(error.localizedDescription)}};Button("Restaurer JSON (fusion)"){importing=true};Text("Les entrées déjà présentes sont conservées. Les photos sont incluses dans les nouveaux exports. Les réglages de calendrier existants sont conservés.").font(.caption).foregroundStyle(.secondary)}}.padding()}.navigationTitle("Coach")}
 var body:some View{TabView(selection:$tab){NavigationStack{home}.tabItem{Label("Home",systemImage:"house")}.tag(0);NavigationStack{training}.tabItem{Label("Training",systemImage:"dumbbell")}.tag(1);NavigationStack{nutrition}.tabItem{Label("Nutrition",systemImage:"fork.knife")}.tag(2);NavigationStack{progress}.tabItem{Label("Progress",systemImage:"chart.line.uptrend.xyaxis")}.tag(3);NavigationStack{coach}.tabItem{Label("Coach",systemImage:"brain.head.profile")}.tag(4)}.onAppear{guard !loaded else{return};loaded=true;logs=(try? JSONDecoder().decode([String:Entry].self,from:raw)) ?? [:];checks=(try? JSONDecoder().decode([CheckIn].self,from:checkRaw)) ?? [];food=(try? JSONDecoder().decode([String:FoodLog].self,from:foodRaw)) ?? [:];week=min(24,max(1,week));day=min(3,max(0,day));loadPhotos();extra=(try? JSONDecoder().decode(V3Data.self,from:extraRaw)) ?? V3Data();recovery=(try? JSONDecoder().decode([String:RecoveryNote].self,from:recoveryRaw)) ?? [:];equipment=(try? JSONDecoder().decode([String:String].self,from:equipmentRaw)) ?? [:];conditioning=(try? JSONDecoder().decode([String:String].self,from:conditioningRaw)) ?? [:]}.onReceive(clock){t in now=t;if let end=cooldownEnd,t>=end{cooldownEnd=nil;UINotificationFeedbackGenerator().notificationOccurred(.success)};if let end=deadline,t>=end{deadline=nil;UINotificationFeedbackGenerator().notificationOccurred(.success)}}.toolbar{ToolbarItemGroup(placement:.keyboard){Spacer();Button("OK"){editing=false}}}.sheet(isPresented:$recoverySheet){recoveryForm}.sheet(isPresented:$cooldownSheet){cooldownView}.sheet(isPresented:$scanSheet){BarcodeScanner{code in barcode=code;scanSheet=false;lookupBarcode()}}.confirmationDialog("Terminer cette séance, même si elle est partielle ?",isPresented:$confirmFinish,titleVisibility:.visible){Button("Confirmer la fin"){extra.finished[slot(week,day)]=Date();saveExtra();deadline=nil;UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["rh-rest"]);advance()};Button("Annuler",role:.cancel){}}.alert("Road House",isPresented:$showMessage){Button("OK",role:.cancel){}}message:{Text(message)}.fileExporter(isPresented:$exporting,document:backup,contentType:.json,defaultFilename:"RoadHouse-backup"){result in if case .failure(let error)=result{alert(error.localizedDescription)}}.fileImporter(isPresented:$importing,allowedContentTypes:[.json]){result in do{let url=try result.get();let access=url.startAccessingSecurityScopedResource();defer{if access{url.stopAccessingSecurityScopedResource()}};let b=try JSONDecoder().decode(Backup.self,from:Data(contentsOf:url));logs.merge(b.entries){current,_ in current};let ids=Set(checks.map(\.id));checks.append(contentsOf:b.checkins.filter{!ids.contains($0.id)});food.merge(b.food){current,_ in current};if let incoming=b.extra{mergeExtra(incoming)};if let r=b.recovery{recovery.merge(r){a,_ in a}};if let e=b.equipment{equipment.merge(e){a,_ in a}};if let c=b.conditioning{conditioning.merge(c){a,_ in a}};saveV4();restorePhotos(b.photos ?? [:]);save();saveChecks();saveFood();alert("Sauvegarde fusionnée.")}catch{alert(error.localizedDescription)}}}
}

struct FoodItem: Codable, Identifiable { var id=UUID(); var name:String; var kcal:Double; var protein:Double; var carbs:Double; var fat:Double }
struct Meal: Codable, Identifiable { var id=UUID(); var name:String; var items:[FoodItem] }
struct Measure: Codable, Identifiable { var id=UUID(); var date=Date(); var values:[String:String] }
struct V3Data: Codable {
 var finished:[String:Date]=[:]; var substitutions:[String:String]=[:]; var deload:[Int]=[]; var journal:[String:[FoodItem]]=[:]; var favorites:[FoodItem]=[]; var meals:[Meal]=[]; var measures:[Measure]=[]; var start=Date(); var weekdays=[2,3,5,7]
}
let alternatives:[String:String] = ["Incline dumbbell press":"Incline machine press","Bench press":"Machine chest press","Shoulder press":"Machine shoulder press","Cable lateral raise":"Dumbbell lateral raise","Cable fly":"Pec deck","Overhead triceps extension":"Rope pushdown","Pull-ups":"Neutral pulldown","Chest supported row":"Machine row","Lat pulldown":"Assisted pull-up","Reverse pec deck":"Rear delt fly","Incline curl":"Cable curl","Hammer curl":"Rope hammer curl","Hanging leg raise":"Reverse crunch","Squat":"Hack squat","Romanian deadlift":"Dumbbell Romanian deadlift","Bulgarian split squat":"Reverse lunge","Leg curl":"Seated leg curl","Calf raise":"Seated calf raise","Cable crunch":"Machine crunch","Ab wheel":"Dead bug","Dips":"Close grip bench press","Cable row":"Machine seated row","EZ curl":"Dumbbell curl"]
let measurementNames=["Épaules","Poitrine","Bras gauche","Bras droit","Taille","Hanches","Cuisse gauche","Cuisse droite","Mollets"]
extension MainView {
 func fmt(_ n:Double)->String { String(format:"%.1f",n) }
 func slot(_ w:Int,_ d:Int)->String { "\(w)|\(d)" }
 func saveExtra(){if let data=try? JSONEncoder().encode(extra){extraRaw=data}}
 func active(_ w:Int,_ d:Int)->[Exercise]{baseWorkout(w,d).map{e in
 let name=extra.substitutions[slot(w,d)+"|"+e.name] ?? e.name
 return Exercise(name:name,sets:extra.deload.contains(w) ? max(1,(e.sets+1)/2):e.sets,low:e.low,high:e.high)
 }}
 func advance(){if day<3{day+=1}else if week<24{week+=1;day=0};expanded=[]}
 func selectNext(){for w in 1...24{for d in 0..<4{if !completed(w,d){week=w;day=d;expanded=[];return}}}}
 func replacementMenu(_ e:Exercise)->some View {Menu("Remplacer cet exercice"){
 if let original=baseWorkout(week,day).first(where:{$0.name==e.name || alternatives[$0.name]==e.name}){
 Button(original.name){replaceExercise(e,original,original.name)}
 if let alt=alternatives[original.name]{Button(alt){replaceExercise(e,original,alt)}}
 }
 }}
 func replaceExercise(_ e:Exercise,_ original:Exercise,_ name:String){guard !(0..<e.sets).contains(where:{logs[key(e,$0)]?.done == true}),extra.finished[slot(week,day)]==nil else{alert("Remplacement impossible après validation d’une série. Les données sont conservées.");return};extra.substitutions[slot(week,day)+"|"+original.name]=name;expanded.remove(e.name);expanded.insert(name);saveExtra()}
 var deloadPanel:some View{panel{Toggle("Semaine de récupération",isOn:Binding(get:{extra.deload.contains(week)},set:{v in
 guard !(0..<4).contains(where:{doneCount(week,$0)>0 || extra.finished[slot(week,$0)] != nil}) else{alert("Choisis une semaine sans séries validées.");return};extra.deload.removeAll{$0==week};if v{extra.deload.append(week)};saveExtra()}));Text(extra.deload.contains(week) ? "Environ moitié des séries, charge indicative −15 %, 3–4 RIR." : "À envisager toutes les 6–8 semaines selon fatigue et performances.").font(.caption).foregroundStyle(.secondary)}}
 var calendarPanel:some View{panel{Text("Calendrier").font(.headline);DatePicker("Début du programme",selection:Binding(get:{extra.start},set:{extra.start=$0;saveExtra()}),displayedComponents:.date);ForEach(0..<4){d in HStack{Text(names[d]);Spacer();Picker("Jour",selection:Binding(get:{extra.weekdays[d]},set:{v in if !extra.weekdays.enumerated().contains(where:{$0.offset != d && $0.element==v}){extra.weekdays[d]=v;saveExtra()}else{alert("Ce jour est déjà utilisé.")}})){ForEach(1...7,id:\.self){i in Text(Calendar.current.weekdaySymbols[i-1]).tag(i)}}}};Button("Choisir la première séance non terminée"){selectNext()};Text("Date prévue pour la séance sélectionnée : \(nextDate.formatted(date:.abbreviated,time:.omitted))").font(.caption);Button("Activer les rappels à 18 h"){enableReminders()};Button("Désactiver les rappels"){UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:(0..<4).map{"rh-workout-\($0)"})}.font(.caption)}}
 var nextDate:Date{let cal=Calendar.current;let start=cal.startOfDay(for:extra.start);let base=cal.date(byAdding:.day,value:(week-1)*7,to:start) ?? start;let wd=cal.component(.weekday,from:base);return cal.date(byAdding:.day,value:(extra.weekdays[day]-wd+7)%7,to:base) ?? base}
 func enableReminders(){UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound,.badge]){ok,_ in DispatchQueue.main.async{if !ok{alert("Notifications non autorisées dans Réglages.");return};for d in 0..<4{let c=UNMutableNotificationContent();c.title="ROAD HOUSE";c.body="Séance \(names[d]) prévue aujourd’hui.";c.sound = .default;var dc=DateComponents();dc.weekday=extra.weekdays[d];dc.hour=18;let request=UNNotificationRequest(identifier:"rh-workout-\(d)",content:c,trigger:UNCalendarNotificationTrigger(dateMatching:dc,repeats:true));UNUserNotificationCenter.current().add(request)};alert("Rappels hebdomadaires activés. Modifie-les en réactivant après un changement de jours.")}}}
 func scheduleRest(_ seconds:Int){let c=UNMutableNotificationContent();c.title="ROAD HOUSE";c.body="Repos terminé.";c.sound = .default;let center=UNUserNotificationCenter.current();center.removePendingNotificationRequests(withIdentifiers:["rh-rest"]);center.add(UNNotificationRequest(identifier:"rh-rest",content:c,trigger:UNTimeIntervalNotificationTrigger(timeInterval:Double(seconds),repeats:false)))}
 var journalPanel:some View{panel{Text("Journal alimentaire").font(.headline);Text("Les portions ajoutées s’ajoutent aux totaux existants. Ne saisis pas deux fois les mêmes aliments. Valeurs à renseigner par portion.").font(.caption).foregroundStyle(.secondary);TextField("Aliment",text:$foodName);HStack{TextField("kcal",text:$foodK);TextField("P (g)",text:$foodP);TextField("G (g)",text:$foodC);TextField("L (g)",text:$foodF)}.keyboardType(.decimalPad);TextField("Nombre de portions",text:$portions).keyboardType(.decimalPad);Button("Ajouter au journal"){if let item=makeFood(){addFood(item)}};Button("Enregistrer comme favori"){if let item=makeFood(){extra.favorites.append(item);saveExtra()}};Divider();Text("Favoris").font(.headline);ForEach(extra.favorites){f in HStack{Button(f.name){addFood(f)};Spacer();Button(role:.destructive){extra.favorites.removeAll{$0.id==f.id};saveExtra()}label:{Image(systemName:"trash")}}};Text("Repas favoris").font(.headline);TextField("Nom du repas",text:$mealName);Button("Sauver le journal du jour comme repas"){let items=extra.journal[today] ?? [];guard !items.isEmpty,!mealName.trimmingCharacters(in:.whitespaces).isEmpty else{return};extra.meals.append(Meal(name:mealName,items:items));mealName="";saveExtra()};ForEach(extra.meals){m in HStack{Button(m.name){for f in m.items{addFood(f)}};Spacer();Button(role:.destructive){extra.meals.removeAll{$0.id==m.id};saveExtra()}label:{Image(systemName:"trash")}}};Divider();ForEach(extra.journal[today] ?? []){f in HStack{VStack(alignment:.leading){Text(f.name);Text("\(fmt(f.kcal)) kcal · P \(fmt(f.protein)) g").font(.caption)};Spacer();Button(role:.destructive){removeFood(f)}label:{Image(systemName:"trash")}}}}}
 func makeFood()->FoodItem?{guard !foodName.trimmingCharacters(in:.whitespaces).isEmpty,let k=number(foodK),let p=number(foodP),let c=number(foodC),let f=number(foodF),let n=number(portions),[k,p,c,f,n].allSatisfy({$0.isFinite && $0>=0}),n>0,n<=100,k<=10000,p<=1000,c<=1000,f<=1000 else{alert("Renseigne le nom, les quatre valeurs numériques et les portions.");return nil};return FoodItem(name:foodName,kcal:k*n,protein:p*n,carbs:c*n,fat:f*n)}
 func addFood(_ item:FoodItem){var f=item;f.id=UUID();extra.journal[today,default:[]].append(f);adjustFood(f,1);saveExtra()}
 func removeFood(_ item:FoodItem){extra.journal[today]?.removeAll{$0.id==item.id};adjustFood(item,-1);saveExtra()}
 func adjustFood(_ f:FoodItem,_ direction:Double){var x=food[today,default:FoodLog()];x.kcal=fmt(max(0,(number(x.kcal) ?? 0)+f.kcal*direction));x.protein=fmt(max(0,(number(x.protein) ?? 0)+f.protein*direction));x.carbs=fmt(max(0,(number(x.carbs) ?? 0)+f.carbs*direction));x.fat=fmt(max(0,(number(x.fat) ?? 0)+f.fat*direction));food[today]=x;saveFood()}
 var measurementPanel:some View{panel{Text("Mensurations (cm)").font(.headline);ForEach(measurementNames,id:\.self){name in HStack{Text(name);Spacer();TextField("cm",text:Binding(get:{measureDraft[name] ?? ""},set:{measureDraft[name]=$0})).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width:90)}};Button("Enregistrer les mensurations"){let valid=measureDraft.filter{if let n=number($0.value){return n.isFinite && n>0 && n<300};return false};guard !valid.isEmpty else{alert("Ajoute une mesure valide.");return};extra.measures.append(Measure(values:valid));measureDraft=[:];saveExtra()};ForEach(extra.measures.reversed()){m in VStack(alignment:.leading){Text(m.date.formatted(date:.abbreviated,time:.omitted)).font(.caption);ForEach(m.values.keys.sorted(),id:\.self){k in Text("\(k) : \(m.values[k] ?? "") cm").font(.caption)}}}}}
 var comparisonPanel:some View{panel{Text("Avant / après · \(pose)").font(.headline);let matches=photos.filter{$0.lastPathComponent.contains("-\(pose)-")}.sorted{a,b in let ad=(try? a.resourceValues(forKeys:[.creationDateKey]).creationDate) ?? .distantPast;let bd=(try? b.resourceValues(forKeys:[.creationDateKey]).creationDate) ?? .distantPast;return ad<bd};if matches.count>=2,let first=matches.first,let last=matches.last{HStack{compareImage(first,"Avant");compareImage(last,"Après")}}else{Text("Ajoute deux photos de la même pose.").font(.caption).foregroundStyle(.secondary)}}}
 func compareImage(_ url:URL,_ label:String)->some View{VStack{if let image=UIImage(contentsOfFile:url.path){Image(uiImage:image).resizable().scaledToFit().frame(maxHeight:230)};Text(label).font(.caption);Text(String(url.lastPathComponent.prefix(10))).font(.caption2)}.frame(maxWidth:.infinity)}
 var stagnationPanel:some View{panel{Text("Détection des stagnations").font(.headline);ForEach(active(week,day)){e in let history=(1..<max(1,week)).filter{!extra.deload.contains($0)}.compactMap{w -> Double? in let a=(0..<e.sets).compactMap{logs[key(e,$0,w)]}.filter{$0.done};guard a.count==e.sets, !a.isEmpty else{return nil};let scores=a.compactMap{x -> Double? in guard let kg=number(x.kg),kg.isFinite,let r=Int(x.reps),r>0 else{return nil};return kg>0 ? kg*(1+Double(r)/30):Double(r)};return scores.max()};if history.count>=3{let recent=Array(history.suffix(3));if let first=recent.first,let last=recent.last,last<=first*1.01{Text("\(e.name) : progression faible sur 3 séances. Vérifie technique, sommeil et récupération.").font(.caption)}}};Text("Signal indicatif : trois séances comparables nécessaires. Pas de diagnostic ni augmentation automatique.").font(.caption).foregroundStyle(.secondary)}}
 var extraReport:String{var lines=["Semaines de récupération : \(extra.deload.sorted())"];for k in extra.finished.keys.sorted(){lines.append("Séance clôturée : \(k)")};for k in extra.substitutions.keys.sorted(){lines.append("Remplacement \(k) : \(extra.substitutions[k] ?? "")")};for m in extra.measures{lines.append("\(m.date.formatted(date:.abbreviated,time:.omitted)) mensurations : \(m.values)")};return lines.joined(separator:"\n")}
 func mergeExtra(_ incoming:V3Data){extra.finished.merge(incoming.finished){a,_ in a};extra.substitutions.merge(incoming.substitutions){a,_ in a};extra.deload=Array(Set(extra.deload+incoming.deload));for (k,v) in incoming.journal{if extra.journal[k]==nil{extra.journal[k]=v}};let f=Set(extra.favorites.map(\.id));extra.favorites += incoming.favorites.filter{!f.contains($0.id)};let m=Set(extra.meals.map(\.id));extra.meals += incoming.meals.filter{!m.contains($0.id)};let b=Set(extra.measures.map(\.id));extra.measures += incoming.measures.filter{!b.contains($0.id)};saveExtra()}
}

struct RecoveryNote: Codable { var date=Date(); var zone:String; var score:Int; var exercise:String; var notes:String; var energy:Int }
let dalton:[Exercise] = [
 .init(name:"Incline dumbbell press",sets:3,low:8,high:10), .init(name:"Pull-ups",sets:3,low:6,high:10), .init(name:"TRX row",sets:3,low:10,high:12), .init(name:"Cable lateral raise",sets:3,low:12,high:20), .init(name:"Farmer carry",sets:3,low:30,high:40), .init(name:"Sled push",sets:3,low:15,high:20), .init(name:"Pallof press",sets:3,low:10,high:12)]

let frenchNames:[String:String] = ["Incline dumbbell press":"Développé incliné haltères","Bench press":"Développé couché","Shoulder press":"Développé épaules","Cable lateral raise":"Élévation latérale poulie","Cable fly":"Écarté poulie","Overhead triceps extension":"Extension triceps au-dessus de la tête","Pull-ups":"Tractions","Chest supported row":"Rowing poitrine appuyée","Lat pulldown":"Tirage vertical","Reverse pec deck":"Oiseau machine","Incline curl":"Curl incliné","Hammer curl":"Curl marteau","Hanging leg raise":"Relevés de jambes suspendu","Squat":"Squat","Romanian deadlift":"Soulevé de terre roumain","Bulgarian split squat":"Fentes bulgares","Leg curl":"Flexion des jambes","Calf raise":"Extensions mollets","Cable crunch":"Crunch poulie","Ab wheel":"Roue abdominale","Dips":"Dips","Cable row":"Tirage horizontal","EZ curl":"Curl barre EZ","TRX row":"Tirage TRX","Farmer carry":"Marche du fermier","Sled push":"Poussée de traîneau","Pallof press":"Gainage anti-rotation"]
extension MainView {
 var daltonConditioning:some View{panel{Text("Dalton · mobilité et cardio").font(.headline);Text("Échauffement : 5 min de mobilité et marche. Après les exercices : 8–10 min de rameur ou vélo, intervalles modérés (30 s / 90 s). Pas d’effort explosif douloureux.").font(.caption);TextField("Cardio réalisé : durée, distance, ressenti",text:Binding(get:{conditioning[slot(week,day)] ?? ""},set:{conditioning[slot(week,day)]=$0;saveV4()}))}}
 func baseWorkout(_ w:Int,_ d:Int)->[Exercise]{if d != 3{return workouts[d]};let prefix="\(w)|3|";if logs.keys.contains(where:{$0.hasPrefix(prefix) && ( $0.contains("|Dips|") || $0.contains("|Cable row|") || $0.contains("|EZ curl|") || $0.contains("|Reverse pec deck|") || $0.contains("|Overhead triceps extension|"))}){return workouts[d]};return dalton}
 func frenchName(_ e:Exercise)->String{frenchNames[e.name] ?? e.name}
 func unitFor(_ e:Exercise)->String{["Farmer carry","Sled push"].contains(e.name) ? "m" : "reps"}
 func restFor(_ e:Exercise)->Int{let n=e.name.lowercased();if n.contains("squat") || n.contains("deadlift") || n.contains("sled"){return 180};if n.contains("press") && !n.contains("pallof") || n.contains("row") || n.contains("pull") || n.contains("dip") || n.contains("carry") || n.contains("lunge"){return 120};return 90}
 func exerciseIcon(_ e:Exercise)->String{let n=e.name.lowercased();if n.contains("carry"){return "figure.walk"};if n.contains("sled"){return "figure.run"};if n.contains("squat") || n.contains("leg curl") || n.contains("calf") || n.contains("deadlift"){return "figure.strengthtraining.functional"};if n.contains("row") || n.contains("pull"){return "arrow.down.to.line"};if n.contains("raise") || n.contains("fly"){return "arrow.left.and.right"};if n.contains("crunch") || n.contains("pallof") || n.contains("ab wheel"){return "figure.core.training"};return "dumbbell.fill"}
 func technique(_ e:Exercise)->String{switch e.name{case "Cable lateral raise":return "Poulie basse, monte le bras sur le côté, pas devant le torse. Amplitude indolore.";case "Cable fly":return "Rapproche les mains devant la poitrine, coudes souples ; ne force pas l’étirement.";case "Bench press","Incline dumbbell press":return "Descente contrôlée, sans dépasser l’amplitude indolore ; omoplates stables.";case "Farmer carry":return "Marche droite, charge par main, distance en mètres.";case "Sled push":return "Pousse le traîneau sur la distance indiquée, charge ajoutée en kg.";case "Pallof press":return "Résiste à la rotation du tronc ; répétitions par côté.";case "TRX row":return "Tire le buste vers les poignées, corps gainé ; maintiens une seconde.";default:return "Mouvement contrôlé, amplitude confortable, sans élan ni douleur."}}
 func equipmentMenu(_ e:Exercise)->some View{let k=slot(week,day)+"|"+e.name;return VStack(alignment:.leading){Menu("Matériel : "+(equipment[k] ?? (e.name=="Bench press" ? "Non précisé" : "Standard"))){ForEach(["Haltères","Smith (disques seuls)","Barre (poids total)","Poulie (par côté)","Machine","Poids du corps / lest","TRX","Traîneau"],id:\.self){v in Button(v){equipment[k]=v;saveV4()}}};Text("Haltères : kg par main · Smith : disques seuls · barre : total.").font(.caption2).foregroundStyle(.secondary)}}
 func saveV4(){if let d=try? JSONEncoder().encode(recovery){recoveryRaw=d};if let d=try? JSONEncoder().encode(equipment){equipmentRaw=d};if let d=try? JSONEncoder().encode(conditioning){conditioningRaw=d}}
 func painWarning(_ e:Exercise)->Bool{recovery.values.contains{r in r.score>0 && (r.exercise==e.name || (r.zone.contains("Épaule") && ["press","fly","dip","raise"].contains(where:{e.name.lowercased().contains($0)})))}}
 func openRecovery(_ only:Bool=false){recoveryOnly=only;painZone="Aucune";painScore=0;painExercise=active(week,day).first?.name ?? "";painNotes="";energy=3;recoverySheet=true}
 var recoveryForm:some View{NavigationStack{Form{Section("Ressenti"){Stepper("Énergie : \(energy)/5",value:$energy,in:1...5);Picker("Douleur",selection:$painZone){ForEach(["Aucune","Épaule gauche","Épaule droite","Coude","Poignet","Dos","Hanche","Genou","Autre"],id:\.self){Text($0)}};if painZone != "Aucune"{Stepper("Intensité : \(painScore)/10",value:$painScore,in:0...10);Picker("Exercice",selection:$painExercise){ForEach(active(week,day)){Text($0.name).tag($0.name)}};TextField("Quand ? Quel mouvement ?",text:$painNotes);Text("Évite les mouvements douloureux. Consulte si la douleur persiste ; douleur brutale intense ou impossibilité de lever le bras : avis urgent.").foregroundStyle(.orange)}};Button(recoveryOnly ? "Enregistrer la douleur" : "Enregistrer et terminer"){finishWithRecovery()}.disabled(painZone != "Aucune" && painScore==0)}.navigationTitle("Bilan de séance").toolbar{ToolbarItem(placement:.cancellationAction){Button("Annuler"){recoverySheet=false}}}}}
 func finishWithRecovery(){let k=slot(week,day);recovery[k]=RecoveryNote(zone:painZone,score:painZone=="Aucune" ? 0:painScore,exercise:painExercise,notes:painNotes,energy:energy);saveV4();if recoveryOnly{recoverySheet=false;return};let performed=active(week,day).filter{e in (0..<e.sets).contains{logs[key(e,$0)]?.done == true}};cooldownItems=["Marche lente et respiration · 60 s"];if painZone=="Aucune" && !recovery.values.contains(where:{$0.score>0 && $0.zone.contains("Épaule")}) && performed.contains(where:{$0.name.contains("press") || $0.name.contains("fly")}){cooldownItems.append("Mobilité thoracique douce · 30 s par côté")};if performed.contains(where:{$0.name.lowercased().contains("squat") || $0.name.lowercased().contains("deadlift") || $0.name.lowercased().contains("leg")}) && !["Genou","Hanche","Dos"].contains(painZone){cooldownItems.append("Quadriceps et ischios, amplitude confortable · 30 s par côté")};if performed.contains(where:{$0.name.lowercased().contains("row") || $0.name.lowercased().contains("pull")}) && painZone=="Aucune" && !recovery.values.contains(where:{$0.score>0 && $0.zone.contains("Épaule")}){cooldownItems.append("Mobilité douce du dos · 60 s")};cooldownDone=[];cooldownEnd=nil;cooldownCurrent="";extra.finished[k]=Date();saveExtra();deadline=nil;UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["rh-rest"]);recoverySheet=false;advance();DispatchQueue.main.asyncAfter(deadline:.now()+0.5){cooldownSheet=true}}
 var cooldownView:some View{NavigationStack{List{Text("Retour au calme facultatif, sans douleur ni étirement forcé.");if let end=cooldownEnd{Text("\(cooldownCurrent) · \(max(0,Int(ceil(end.timeIntervalSince(now))))) s").font(.headline).foregroundStyle(gold)};ForEach(cooldownItems,id:\.self){item in HStack{Button{if cooldownDone.contains(item){cooldownDone.remove(item)}else{cooldownDone.insert(item)}}label:{Label(item,systemImage:cooldownDone.contains(item) ? "checkmark.circle.fill":"circle")}.buttonStyle(.borderless);Spacer();Button{cooldownCurrent=item;cooldownEnd=Date().addingTimeInterval(60)}label:{Image(systemName:"timer")}.buttonStyle(.borderless)}};Button("Terminer"){cooldownEnd=nil;cooldownSheet=false}}.navigationTitle("Cooldown")}}

 var recoveryHistory:some View{panel{Text("Douleurs et récupération").font(.headline);if recovery.isEmpty{Text("Aucun bilan de séance.").foregroundStyle(.secondary)};ForEach(recovery.keys.sorted().reversed(),id:\.self){k in if let r=recovery[k]{Text("\(k) · \(r.zone) · \(r.score)/10 · énergie \(r.energy)/5");Text(r.notes).font(.caption)}};Text("Une douleur persistante nécessite une évaluation ; le coach ne pose pas de diagnostic.").font(.caption)}}
 func photoBackup()->[String:Data]{var out:[String:Data]=[:];for u in photos{if let d=try? Data(contentsOf:u){out[u.lastPathComponent]=d}};return out}
 func restorePhotos(_ incoming:[String:Data]){try? FileManager.default.createDirectory(at:photoFolder,withIntermediateDirectories:true);for (name,data) in incoming where name==URL(fileURLWithPath:name).lastPathComponent && name.hasSuffix(".jpg") && UIImage(data:data) != nil{let u=photoFolder.appendingPathComponent(name);if !FileManager.default.fileExists(atPath:u.path){try? data.write(to:u,options:.atomic)}};loadPhotos()}
}

struct CatalogFood: Identifiable { var id:String{name}; var name:String; var kcal:Double; var protein:Double; var carbs:Double; var fat:Double }
// Approximate generic nutritional values per 100 g; product labels take precedence.
let foodCatalog:[CatalogFood] = """
Poulet blanc cuit|165|31|0|3.6
Poulet cuisse cuite|209|26|0|11
Dinde cuite|135|29|0|2
Bœuf steak maigre cuit|200|29|0|9
Bœuf haché 5% cru|137|21|0|5
Bœuf haché 15% cru|215|19|0|15
Porc filet cuit|143|26|0|3.5
Jambon blanc|115|20|1|3
Bacon cuit|450|33|1|35
Agneau cuit|250|25|0|17
Saucisse porc|300|14|2|26
Canard sans peau cuit|200|28|0|10
Saumon cru|208|20|0|13
Saumon fumé|117|18|0|4
Thon nature égoutté|116|26|0|1
Cabillaud cru|82|18|0|0.7
Crevettes cuites|99|24|0.2|0.3
Sardines à l'huile égouttées|208|25|0|11
Maquereau cru|205|19|0|14
Truite crue|148|20|0|7
Moules cuites|172|24|7|4.5
Œuf entier|143|12.6|0.7|9.5
Blanc d'œuf|52|11|0.7|0.2
Tofu ferme|144|17|3|9
Tempeh|192|20|8|11
Lentilles cuites|116|9|20|0.4
Pois chiches cuits|164|9|27|2.6
Haricots rouges cuits|127|8.7|23|0.5
Haricots blancs cuits|139|9.7|25|0.4
Edamame cuit|121|12|9|5
Riz blanc cru|360|7|80|0.7
Riz blanc cuit|130|2.7|28|0.3
Riz brun cru|370|8|77|3
Riz brun cuit|123|2.7|26|1
Pâtes crues|350|12|72|1.5
Pâtes cuites|158|5.8|31|0.9
Quinoa cru|368|14|64|6
Quinoa cuit|120|4.4|21|1.9
Couscous sec|376|13|77|0.6
Couscous cuit|112|3.8|23|0.2
Flocons d'avoine|370|13|60|7
Pain complet|247|13|41|3.4
Pain blanc|265|9|49|3.2
Baguette|270|9|56|1
Bagel nature|250|10|48|1.5
Tortilla blé|310|8|52|8
Pommes de terre cuites|87|2|20|0.1
Patate douce cuite|90|2|21|0.2
Gnocchis|150|4|31|1
Polenta cuite|70|1.5|15|0.3
Lait entier|61|3.2|4.8|3.3
Lait demi-écrémé|47|3.5|4.8|1.6
Lait écrémé|34|3.4|5|0.1
Yaourt grec 2%|73|10|4|2
Skyr nature|63|11|4|0.2
Fromage blanc 0%|47|8|4|0.2
Cottage cheese|98|11|3.4|4.3
Cheddar|403|25|1.3|33
Mozzarella|280|22|3|20
Parmesan|431|38|4|29
Feta|264|14|4|21
Whey générique|400|80|8|6
Beurre|717|0.9|0.1|81
Huile olive|884|0|0|100
Huile colza|884|0|0|100
Huile coco|892|0|0|100
Beurre cacahuète|588|25|20|50
Amandes|579|21|22|50
Noix|654|15|14|65
Noix cajou|553|18|30|44
Pistaches|560|20|27|45
Graines chia|486|17|42|31
Graines lin|534|18|29|42
Avocat|160|2|8.5|14.7
Banane|89|1.1|23|0.3
Pomme|52|0.3|14|0.2
Poire|57|0.4|15|0.1
Orange|47|0.9|12|0.1
Clémentine|47|0.9|12|0.2
Kiwi|61|1.1|15|0.5
Mangue|60|0.8|15|0.4
Ananas|50|0.5|13|0.1
Raisin|69|0.7|18|0.2
Fraise|32|0.7|7.7|0.3
Myrtille|57|0.7|14|0.3
Framboise|52|1.2|12|0.7
Pastèque|30|0.6|7.6|0.2
Dattes séchées|282|2.5|75|0.4
Brocoli|34|2.8|6.6|0.4
Carotte|41|0.9|10|0.2
Épinards|23|2.9|3.6|0.4
Courgette|17|1.2|3.1|0.3
Tomate|18|0.9|3.9|0.2
Concombre|15|0.7|3.6|0.1
Poivron rouge|31|1|6|0.3
Champignon|22|3.1|3.3|0.3
Chou-fleur|25|1.9|5|0.3
Haricots verts|31|1.8|7|0.2
Petits pois|81|5.4|14|0.4
Maïs cuit|96|3.4|21|1.5
Aubergine|25|1|6|0.2
Oignon|40|1.1|9|0.1
Asperges|20|2.2|3.9|0.1
Betterave|43|1.6|10|0.2
Laitue|15|1.4|2.9|0.2
Houmous|166|8|14|10
Chocolat noir|598|8|46|43
Miel|304|0.3|82|0
Confiture|250|0.3|65|0.1
Jus orange|45|0.7|10|0.2
Lait soja nature|33|3.3|0.7|1.8
Lait avoine|46|1|7|1.5
""".split(separator:"\n").compactMap{line in let a=line.split(separator:"|").map(String.init);guard a.count==5,let k=Double(a[1]),let p=Double(a[2]),let c=Double(a[3]),let f=Double(a[4]) else{return nil};return CatalogFood(name:a[0],kcal:k,protein:p,carbs:c,fat:f)}
extension MainView {
 var catalogPanel:some View{panel{Text("Bibliothèque alimentaire").font(.headline);Text("Valeurs génériques approximatives pour 100 g. Vérifie cru/cuit et l’étiquette.").font(.caption);TextField("Rechercher un aliment",text:$searchFood);ForEach(Array(foodCatalog.filter{searchFood.isEmpty ? false : $0.name.localizedCaseInsensitiveContains(searchFood)}.prefix(20))){f in Button(f.name){chosenFood=f;grams="100";editing=false}};HStack{TextField("Code-barres",text:$barcode).keyboardType(.numberPad);Button("Chercher"){lookupBarcode()}.disabled(lookupBusy)};Button("Scanner un code-barres"){if DataScannerViewController.isSupported && DataScannerViewController.isAvailable{scanSheet=true}else{alert("Scanner indisponible. Saisis le code manuellement.")}};if lookupBusy{ProgressView()};if let f=chosenFood{Text(f.name).font(.headline);TextField("Quantité (g)",text:$grams).keyboardType(.decimalPad);let q=max(0,min(10000,number(grams) ?? 0))/100;Text("\(fmt(f.kcal*q)) kcal · P \(fmt(f.protein*q)) · G \(fmt(f.carbs*q)) · L \(fmt(f.fat*q)) g");Button("Ajouter au journal"){guard q>0,q.isFinite else{return};addFood(FoodItem(name:f.name+" · \(fmt(q*100)) g",kcal:f.kcal*q,protein:f.protein*q,carbs:f.carbs*q,fat:f.fat*q));chosenFood=nil;searchFood="";editing=false}.buttonStyle(.borderedProminent)};if let yesterday=Calendar.current.date(byAdding:.day,value:-1,to:Date())?.formatted(.iso8601.year().month().day().dateSeparator(.dash)),let items=extra.journal[yesterday],!items.isEmpty{Menu("Reprendre un aliment d’hier"){ForEach(items){f in Button(f.name){addFood(f)}}}};Text("Codes-barres : Open Food Facts (ODbL), connexion nécessaire. Seul le code produit est transmis.").font(.caption2).foregroundStyle(.secondary)}}
 func lookupBarcode(){let code=barcode.trimmingCharacters(in:.whitespacesAndNewlines);guard [8,12,13,14].contains(code.count),code.allSatisfy({$0.isASCII && $0.isNumber}),!lookupBusy,let url=URL(string:"https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=product_name,nutriments") else{alert("Code-barres invalide ou recherche en cours.");return};lookupBusy=true;Task{do{var request=URLRequest(url:url);request.setValue("RoadHousePersonal/4.0 (personal nutrition journal)",forHTTPHeaderField:"User-Agent");let (data,response)=try await URLSession.shared.data(for:request);guard (response as? HTTPURLResponse)?.statusCode==200,let root=try JSONSerialization.jsonObject(with:data) as? [String:Any],let product=root["product"] as? [String:Any],let n=product["nutriments"] as? [String:Any],let name=product["product_name"] as? String,let k=n["energy-kcal_100g"] as? Double,let p=n["proteins_100g"] as? Double,let c=n["carbohydrates_100g"] as? Double,let f=n["fat_100g"] as? Double,[k,p,c,f].allSatisfy({$0.isFinite && $0>=0}) else{throw NSError(domain:"Food",code:1,userInfo:[NSLocalizedDescriptionKey:"Produit absent ou données nutritionnelles incomplètes."])};chosenFood=CatalogFood(name:name,kcal:k,protein:p,carbs:c,fat:f);grams="100";lookupBusy=false}catch{lookupBusy=false;alert(error.localizedDescription)}}}
}
struct BarcodeScanner: UIViewControllerRepresentable {
 var onCode:(String)->Void
 func makeCoordinator()->Coordinator{Coordinator(onCode)}
 func makeUIViewController(context:Context)->DataScannerViewController{let v=DataScannerViewController(recognizedDataTypes:[.barcode(symbologies:[.ean8,.ean13,.upce,.code128])],qualityLevel:.balanced,recognizesMultipleItems:false,isHighFrameRateTrackingEnabled:false,isHighlightingEnabled:true);v.delegate=context.coordinator;try? v.startScanning();return v}
 func updateUIViewController(_ uiViewController:DataScannerViewController,context:Context){}
 static func dismantleUIViewController(_ uiViewController:DataScannerViewController,coordinator:Coordinator){uiViewController.stopScanning()}
 final class Coordinator:NSObject,DataScannerViewControllerDelegate{let onCode:(String)->Void;var sent=false;init(_ onCode:@escaping(String)->Void){self.onCode=onCode};func dataScanner(_ dataScanner:DataScannerViewController,didAdd addedItems:[RecognizedItem],allItems:[RecognizedItem]){guard !sent else{return};for item in addedItems{if case .barcode(let b)=item,let code=b.payloadStringValue{sent=true;dataScanner.stopScanning();onCode(code);return}}}}
}
