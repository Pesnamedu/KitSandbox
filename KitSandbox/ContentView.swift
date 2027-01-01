import SwiftUI
import Sliders
import Playgrounds
import AVFoundation
import UniformTypeIdentifiers
public import Combine

struct trimKey: Hashable, Codable {
    var id: Int
    var kitPart: String
}

struct trimValues: Codable {
    var startTrim: Float
    var endTrim: Float
}

struct ContentView: View {
    init() {
        print(Date())
        /*
        print("-reseting all kits")
        kitNames.removeAll()
        kitSongURLs.removeAll()
        kitImageURLs.removeAll()
        songsDurations.removeAll()
        kitsTrimms.removeAll()
         */
        playingPlayID = 0
        print("Image URLs:")
        print(kitImageURLs)
        print("Kit trimValues:")
        print(kitsTrimms)
        print()
    }
    
    @State private var minAppWidth: CGFloat = 740
    @State private var minAppHeight: CGFloat = 600
    
    @State private var STATE: String = "main"
    
    @State private var player: AVAudioPlayer?
    @State private var doFileImporter: Bool = false
    @State private var importType: UTType = .plainText
    @AppStorage("songURLs") private var kitSongURLs: [URL] = []
    @AppStorage("songNames") private var kitNames: [String] = []
    @AppStorage("imageURLs") private var kitImageURLs: [URL] = []
    @State private var songName: String = ""
    @State private var songURL: URL = URL(fileURLWithPath: "")
    @State private var imageURL: URL = URL(fileURLWithPath: "")
    @State private var disabledMessage: String = ""
    
    @State private var winX: Double = 2000
    @State private var winY: Double = 1500
    //MARK: Body
    let timer = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()
    var body: some View {
        ZStack {
            switch STATE {
            case "main": mainMenuView
            case "start": startMenuView
            case "order": orderPartsListView
            case "trim": trimSongView
            case "editingKit": editingKitView
            case "deletingKit": deletingKitView
            case "addTrim": addTrimView
            default: debugTestView
            }
            
            GeometryReader { geometry in
                ZStack {
                    Text("X \(winX); Y \(winY)")
                        .font(.system(size: 8, weight: .regular, design: .monospaced))
                        .opacity(0)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                .onGeometryChange(for: CGSize.self) { proxy in
                    proxy.size
                } action: { newValue in
                    winX = Double(newValue.width)
                    winY = Double(newValue.height)
                }
            }
        }.frame(minWidth: minAppWidth, maxWidth: 10000, minHeight: minAppHeight, maxHeight: 10000)
        .onReceive(timer) { _ in
            if !isEditing {
                currentTime = Float(player?.currentTime ?? 0.0)
            }
            if endAudioAt != -1 {
                if currentTime >= endAudioAt {
                    player?.stop()
                    isPlaying = false
                }
            }
        }
    }
    @State private var isChoosingToEdit: Bool = false //runing out of ideas for variable names
    @State private var isChoosingToDelete: Bool = false
    //MARK: Debug test
    @State private var isLoading: Bool = false
    var debugTestView: some View {
        ZStack {
            
            kitInspectUI()
                .padding(.top, 50)
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    HStack(spacing: 0) {
                        Button(action: {
                            if isChoosingToEdit {
                                isChoosingToEdit = false
                            } else {
                                isChoosingToEdit = true
                                if !loadedWaveForm {
                                    isLoading = true
                                    Task {
                                        
                                        do {
                                            waveform = try makeWaveform(from: songURL)
                                            loadedWaveForm = true
                                            print(waveform)
                                        } catch {
                                            print("error making waveform")
                                        }
                                        isLoading = false
                                    }
                                }
                            }
                        }) {
                            Capsule()
                                .frame(width: buttonFrame+10, height: 45, alignment: .leading)
                                .foregroundStyle(Color.gray.opacity(0.0001))
                                .overlay() {
                                    if !isLoading {
                                        Image(systemName: isChoosingToEdit ? "pencil.slash" : "pencil")
                                            .font(.system(size: 20))
                                            .foregroundStyle(isChoosingToDelete ? Color.gray.opacity(0.6) : Color.white)
                                            .offset(x: -0.5*(buttonFrame-40))
                                    } else {
                                        ProgressView()
                                            .offset(x: -0.5*(buttonFrame-40))
                                    }
                                }
                                .background() {
                                    if hoveringOver == "editKitParts" {
                                        Capsule()
                                            .frame(width: buttonFrame, height: 35)
                                            .foregroundStyle(.ultraThinMaterial)
                                    }
                                }
                        }
                        
                    }.buttonStyle(.plain)
                        //.frame(width: buttonFrame, height: 45)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.trailing, 20)
                        .overlay() {
                            Text(isLoading ? "Loading..." : "Edit parts")
                                .font(.system(size: 15))
                                .opacity((buttonFrame-100)/40)
                                .allowsHitTesting(false)
                        }
                        .onHover() { hover in
                            if hover {
                                hoveringOver = "editKitParts"
                                buttonFrame = 40
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7, blendDuration: 0)) {
                                    buttonFrame = 140
                                }
                            } else {
                                hoveringOver = ""
                                //buttonFrame = 140
                                Task {
                                    try? await Task.sleep(nanoseconds: 300_000_000)
                                    if hoveringOver == "" {
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.5, blendDuration: 0)) {
                                            buttonFrame = 40
                                        }
                                    }
                                }
                            }
                        }
                }.padding(.bottom, 20)
            }
           
        }
        .background {
            ZStack {
                if let nsImage = loadImage(from: kitImageURLs[kitID]) {
                    Image(nsImage: nsImage)
                        .resizable()
                        //.scaledToFill()
                        .frame(width: winX, height: winY + 50)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        //.padding(.bottom, 40)
                }
                Rectangle()
                    .foregroundStyle(.ultraThinMaterial)
                    .frame(width: winX, height: winY)
                    .padding(.top, 50)
            }
        }.ignoresSafeArea()
        .toolbar() {
            ToolbarItem(placement: .principal) {
                HStack {
                    ZStack {
                        if kitImageURLs[kitID] != URL(fileURLWithPath: "") {
                            if let nsImage = loadImage(from: kitImageURLs[kitID]) {
                                Image(nsImage: nsImage)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 30, height: 30)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        } else {
                            RoundedRectangle(cornerRadius: 8)
                                .foregroundStyle(Color.blue)
                                .frame(width: 30, height: 30)
                            Image(systemName: "photo")
                                .font(.system(size: 20))
                        }
                        
                        
                    }
                    Text(kitNames[kitID])
                        .font(.system(size: 25, weight: .bold, design: .default))
                }
            }.sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    player?.pause()
                    isPlaying = false
                    isChoosingToEdit = false
                    loadedWaveForm = false
                    STATE = "main"
                }) {
                    Image(systemName: "house.fill")
                }
            }
        }
    }
    //MARK: kit UI
    func kitInspectUI() -> some View { //how do I name this
        ZStack {
            let kitPartCount = kitsTrimms.keys.filter{ $0.id == kitID }.count
            let kitPartList = kitsTrimms.keys.filter{ $0.id == kitID }.map { $0.kitPart }
            if winX <= 840 {
                ScrollView {
                    VStack {
                        Rectangle()
                            .frame(width: 400, height: 20)
                            .foregroundStyle(Color.black.opacity(0.00001))
                        
                        ForEach(0..<kitPartCount, id: \.self) { index in
                            if kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.endTrim != 0 {
                                ZStack {
                                    VStack(spacing: 3) {
                                        Text(kitPartList[index]).padding(.leading, 50)
                                            .padding(.top, 6)
                                        //Spacer()
                                        audioControls(url: kitSongURLs[kitID], start: kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.startTrim ?? -1, end: kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.endTrim ?? -1, playID: index, isTrimming: false)
                                        //.padding(.trailing, 160)
                                            .frame(height: 30)
                                        
                                    }.frame(width: 350, height: 60)
                                        .background(.ultraThinMaterial)
                                        .clipShape(RoundedRectangle(cornerRadius: 18))
                                    if isChoosingToEdit {
                                        HStack(spacing: 5) {
                                            editKitPartButton(index: index)
                                            deleteKitPartButton(index: index)
                                        }.padding(.leading, 275)
                                            .padding(.bottom, 20)
                                    }
                                    if isChoosingToDelete {
                                        
                                    }
                                }
                            }
                        }
                        Rectangle()
                            .frame(width: 300, height: 20)
                            .foregroundStyle(Color.black.opacity(0.00001))
                    }
                }
            } else {
                HStack(spacing: 0) {
                    ScrollView {
                        let columns = [GridItem(.flexible(minimum: 350, maximum: 400)), GridItem(.flexible(minimum: 350, maximum: 400))]
                        LazyVGrid(columns: columns) {
                            
                            Rectangle()
                                .frame(width: 400, height: 20)
                                .foregroundStyle(Color.black.opacity(0.00001))
                            Rectangle()
                                .frame(width: 400, height: 20)
                                .foregroundStyle(Color.black.opacity(0.00001))
                            
                            ForEach(0..<kitPartCount, id: \.self) { index in
                                if kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.endTrim != 0 {
                                    ZStack {
                                        VStack(spacing: 3) {
                                            Text(kitPartList[index]).padding(.leading, 50)
                                                .padding(.top, 6)
                                            //Spacer()
                                            audioControls(url: kitSongURLs[kitID], start: kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.startTrim ?? -1, end: kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.endTrim ?? -1, playID: index, isTrimming: false)
                                            //.padding(.trailing, 160)
                                                .frame(height: 30)
                                            
                                        }.frame(width: 350, height: 60)
                                            .background(.ultraThinMaterial)
                                            .clipShape(RoundedRectangle(cornerRadius: 18))
                                        if isChoosingToEdit {
                                            HStack(spacing: 5) {
                                                editKitPartButton(index: index)
                                                deleteKitPartButton(index: index)
                                            }.padding(.leading, 275)
                                                .padding(.bottom, 20)
                                        }
                                        if isChoosingToDelete {
                                            
                                        }
                                    }
                                }
                            }
                            if isChoosingToEdit {
                                Button(action: {
                                    if !isLoading {
                                        pickedCustomPartName = false
                                        STATE = "addTrim"
                                    }
                                }) {
                                    if !isLoading {
                                        Image(systemName: "plus.app")
                                            .font(.system(size: 30))
                                            .frame(width: 350, height: 60)
                                            .background(.ultraThinMaterial)
                                            .clipShape(RoundedRectangle(cornerRadius: 18))
                                    } else {
                                        ProgressView()
                                            .frame(width: 350, height: 60)
                                            .background(.ultraThinMaterial)
                                            .clipShape(RoundedRectangle(cornerRadius: 18))
                                    }
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    
                }.onAppear() {print(kitPartList)}
            }
        }
    }
    //MARK: editKitPart Button
    @State private var loadedWaveForm: Bool = false
    func editKitPartButton(index: Int) -> some View {
        ZStack {
            if isChoosingToEdit {
                Button(action: {
                    if !isLoading {
                        print("Song URL: \(songURL)")
                        Task {
                            do {
                                songsDurations.removeAll()
                                player = try AVAudioPlayer(contentsOf: songURL)
                                print("Setting range to 0.0 ... \(Double(player?.duration ?? 0.67))")
                                //range = 0.0...Double(player?.duration ?? 0.67)
                                songsDurations.append(Float(player?.duration ?? 0.67))
                                print(player?.duration ?? "Err loading duration")
                            } catch {
                                print("Failed to load duration: \\(error)")
                            }
                            print("Songs Durations \(songsDurations)")
                            partNumber = index
                            print("Part number: \(partNumber)")
                            if let values = kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[partNumber])] {
                                print(values)
                                let start = values.startTrim
                                let end = values.endTrim
                                player?.stop()
                                previewStart = start
                                previewEnd = end
                                startTrim = String(format: "%.2f", start)
                                endTrim = String(format: "%.2f", end)
                                range = Double(start/songsDurations[0])...Double(end/songsDurations[0])
                                print("-----Range \(range)")
                                print("-----Start \(startTrim)")
                                print("-----End \(endTrim)")
                            }
                            STATE = "trim"
                            
                        }
                        
                        //STATE = "trim"
                    }
                }) {
                    //if !isLoading {
                    Image(systemName: "pencil")
                        .font(.system(size: 15))
                        .frame(width: 30, height: 30)
                        .background {
                            Circle()
                                .frame(width: 30, height: 30)
                                .foregroundStyle(Color.white.opacity(0.0001))
                        }
                    //} else {
                    //    ProgressView()
                    //        .frame(width: 0, height: 0)
                    //}
                }.buttonStyle(.plain)
                    .glassEffect(.regular, in: Circle())
                    .opacity(isLoading ? 0.4 : 1)
                    
            }
        }
    }
    func deleteKitPartButton(index: Int) -> some View {
        ZStack {
            //let kitPartCount = kitsTrimms.keys.filter{ $0.id == kitID }.count
            let kitPartList = kitsTrimms.keys.filter{ $0.id == kitID }.map { $0.kitPart }
            Button(action: {
                kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.startTrim = 0.0
                kitsTrimms[trimKey(id: kitID, kitPart: kitPartList[index])]?.endTrim = 0.0
            }) {
                Image(systemName: "trash")
                    .font(.system(size: 15))
                    .frame(width: 30, height: 30)
                    .background {
                        Circle()
                            .frame(width: 30, height: 30)
                            .foregroundStyle(Color.white.opacity(0.0001))
                    }
            }.buttonStyle(.plain)
                .glassEffect(.regular, in: Circle())
                .opacity(isLoading ? 0.4 : 1)
        }
    }
    
    //MARK: Main menu
    @State private var range = 0.0...1
    @State private var kitID: Int = 0
    @State private var isDeletingKits: Bool = false
    @State private var isEditingKits: Bool = false
    @State private var hoveringOver: String = ""
    @State private var buttonFrame: CGFloat = 40
    var mainMenuView: some View {
        ZStack {
            if kitNames.isEmpty {
                Group {
                    Button(action: {
                        STATE = "start"
                        kitID = 0
                    }) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 18)
                                .foregroundStyle(Color.blue)
                                .frame(width: 150, height: 150)
                            Image(systemName: "plus.app")
                                .font(.system(size: 100))
                        }
                    }.buttonStyle(.plain)
                    Text("Create new Kit")
                }.padding(.bottom, 180)
            } else {
                HStack {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 200, maximum: 300))]) {
                            ForEach(0..<kitNames.count + 1, id: \.self) { index in
                                if index < kitNames.count {
                                    ZStack {
                                        Button(action: {
                                            kitID = index
                                            songName = kitNames[index]
                                            songURL = kitSongURLs[index]
                                            do {
                                                player = try AVAudioPlayer(contentsOf: songURL)
                                            } catch { print("Error loading the song") }
                                            
                                            if !isEditingKits && !isDeletingKits {

                                                STATE = ""
                                                
                                            } else if isEditingKits {
                                                STATE = "editingKit"
                                            } else if isDeletingKits {
                                                STATE = "deletingKit"
                                            }
                                            
                                        }) {
                                            ZStack {
                                                if kitImageURLs.count > index {
                                                    if kitImageURLs[index] == URL(fileURLWithPath: "") {
                                                        RoundedRectangle(cornerRadius: 18)
                                                            .foregroundStyle(Color.gray)
                                                            .frame(width: 150, height: 150)
                                                        Image(systemName: "photo")
                                                            .font(.system(size: 80))
                                                            .allowsHitTesting(false)
                                                    } else {
                                                        if let nsImage = loadImage(from: kitImageURLs[index]) {
                                                            Image(nsImage: nsImage)
                                                                .resizable()
                                                                .scaledToFit()
                                                                .frame(width: 150, height: 150)
                                                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                                        } else {
                                                            RoundedRectangle(cornerRadius: 18)
                                                                .foregroundStyle(Color.gray)
                                                                .frame(width: 150, height: 150)
                                                            Image(systemName: "photo")
                                                                .font(.system(size: 80))
                                                                .allowsHitTesting(false)
                                                        }
                                                    }
                                                } else {
                                                    EmptyView()
                                                }
                                                if isDeletingKits {
                                                    RoundedRectangle(cornerRadius: 18)
                                                        .foregroundStyle(Color.black.opacity(0.6))
                                                        .frame(width: 150, height: 150)
                                                    Image(systemName: "trash")
                                                        .font(.system(size: 100))
                                                        .foregroundStyle(Color.red)
                                                } else if isEditingKits {
                                                    RoundedRectangle(cornerRadius: 18)
                                                        .foregroundStyle(Color.black.opacity(0.6))
                                                        .frame(width: 150, height: 150)
                                                    Image(systemName: "pencil")
                                                        .font(.system(size: 100))
                                                        .foregroundStyle(Color.blue)
                                                }
                                            }
                                        }.buttonStyle(.plain)
                                        Text(kitNames[index])
                                            .padding(.top, 170)
                                            .font(.system(size: 15))
                                    }.frame(width: 150, height: 180)
                                }
                            }
                        }.padding(.top, 10)
                    }.padding(.horizontal, 20)
                    Spacer()
                }
            }
            //MARK: Bottom right menu
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    ZStack {
                        Capsule()
                            .frame(width: 180, height: 80, alignment: .center)
                            .foregroundStyle(Color.black.opacity(0.0001))
                            .onHover { hover in
                                if hover {
                                    withAnimation(.easeOut(duration: 0.3)) {
                                        buttonFrame = 100
                                    }
                                } else {
                                    
                                }
                            }
                            .allowsHitTesting(false)
                        
                        HStack(spacing: 0) {
                            Button(action: {
                                kitID = kitNames.count
                                orderedKitPartsNames = kitPartsNames
                                STATE = "start"
                            }) {
                                UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20, bottomTrailingRadius: 0, topTrailingRadius: 0)
                                    .frame(width: buttonFrame + 10, height: 45)
                                    .foregroundStyle(Color.gray.opacity(0.0001))
                                    .overlay() {
                                        Image(systemName: "plus.app")
                                            .font(.system(size: 20))
                                            .foregroundStyle(isDeletingKits || isEditingKits ? Color.gray.opacity(0.6) : Color.white)
                                            .offset(x: -0.5*(buttonFrame-40))
                                    }
                            }.frame(width: buttonFrame + 10, height: 45, alignment: .leading)
                                .onHover { hover in
                                    if hover {
                                        hoveringOver = "B1"
                                    } else {
                                        hoveringOver = ""
                                    }
                                }
                                .background() {
                                    if hoveringOver == "B1" {
                                        Capsule()
                                            .frame(width: buttonFrame, height: 35)
                                            .foregroundStyle(.ultraThinMaterial)
                                            .opacity(buttonFrame - 99)
                                    }
                                }
                                .overlay() {
                                    Text("Add kit")
                                        .foregroundStyle(isEditingKits || isDeletingKits ? Color.gray : Color.white)
                                        .frame(width: buttonFrame)
                                        .opacity((buttonFrame-40)/60)
                                        .font(.system(size: 15))
                                        .allowsHitTesting(false)
                                        .padding(.leading, 25)
                                }
                            Rectangle()
                                .frame(width: 1, height: 20)
                                .opacity(0.4)
                            Button(action: {
                                if !isDeletingKits {
                                    isEditingKits.toggle()
                                }
                            }) {
                                if !isEditingKits {
                                    Rectangle()
                                        .frame(width: buttonFrame, height: 45)
                                        .foregroundStyle(Color.gray.opacity(0.0001))
                                        .overlay() {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 20))
                                                .foregroundStyle(isDeletingKits ? Color.gray.opacity(0.6) : Color.white)
                                                .offset(x: -0.45*(buttonFrame-40))
                                        }
                                } else {
                                    Rectangle()
                                        .frame(width: buttonFrame, height: 45)
                                        .foregroundStyle(Color.gray.opacity(0.0001))
                                        .overlay() {
                                            Image(systemName: "pencil.slash")
                                                .font(.system(size: 20))
                                                .foregroundStyle(Color.blue)
                                                .offset(x: -0.45*(buttonFrame-40))
                                        }
                                }
                            }.frame(width: buttonFrame, height: 45, alignment: .leading)
                                .onHover { hover in
                                    if hover {
                                        hoveringOver = "B2"
                                    } else {
                                        hoveringOver = ""
                                    }
                                }
                                .background() {
                                    if hoveringOver == "B2" {
                                        Capsule()
                                            .frame(width: buttonFrame - 10, height: 35)
                                            .foregroundStyle(.ultraThinMaterial)
                                            .opacity(buttonFrame - 99)
                                    }
                                }
                                .overlay() {
                                    Text(isEditingKits ? "Cancle" : "Edit")
                                        .foregroundStyle(isDeletingKits ? Color.gray : Color.white)
                                        .frame(width: buttonFrame)
                                        .opacity((buttonFrame-40)/60)
                                        .font(.system(size: 15))
                                        .allowsHitTesting(false)
                                        .padding(.leading, 25)
                                }
                            Rectangle()
                                .frame(width: 1, height: 20)
                                .opacity(0.4)
                            Button(action: {
                                if !isEditingKits {
                                    isDeletingKits.toggle()
                                }
                            }) {
                                if !isDeletingKits {
                                    UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 20, topTrailingRadius: 20)
                                        .frame(width: buttonFrame + 10, height: 45, alignment: .leading)
                                        .foregroundStyle(Color.gray.opacity(0.0001))
                                        .overlay() {
                                            Image(systemName: "trash")
                                                .font(.system(size: 20))
                                                .foregroundStyle(isEditingKits ? Color.gray.opacity(0.6) : Color.white)
                                                .offset(x: -0.5*(buttonFrame-40))
                                        }
                                    
                                } else {
                                    UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 20, topTrailingRadius: 20)
                                        .frame(width: buttonFrame + 10, height: 45)
                                        .foregroundStyle(Color.gray.opacity(0.0001))
                                        .overlay() {
                                            Image(systemName: "trash.slash")
                                                .font(.system(size: 20))
                                                .foregroundStyle(Color.blue)
                                                .offset(x: -0.5*(buttonFrame-40))
                                        }
                                    
                                }
                            }.frame(width: buttonFrame + 10, height: 45, alignment: .leading)
                                .onHover { hover in
                                    if hover {
                                        hoveringOver = "B3"
                                    } else {
                                        hoveringOver = ""
                                    }
                                }
                                .background() {
                                    if hoveringOver == "B3" {
                                        Capsule()
                                            .frame(width: buttonFrame, height: 35)
                                            .foregroundStyle(.ultraThinMaterial)
                                            .opacity(buttonFrame - 99)
                                    }
                                }
                                .overlay() {
                                    Text(isDeletingKits ? "Cancel" : "Delete")
                                        .foregroundStyle(isEditingKits ? Color.gray : Color.white)
                                    //.frame(width: buttonFrame)
                                        .opacity((buttonFrame-40)/60)
                                        .font(.system(size: 15))
                                        .allowsHitTesting(false)
                                        .padding(.leading, 25)
                                }
                            
                        }.buttonStyle(.plain)
                            .glassEffect(.regular, in: Capsule())
                            .onHover { hover in
                                if hover {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7, blendDuration: 0)) {
                                        buttonFrame = 100
                                    }
                                } else {
                                    Task {
                                        try? await Task.sleep(nanoseconds: 300_000_000)
                                        if hoveringOver == "" {
                                            withAnimation(.spring(response: 0.4, dampingFraction: 0.5, blendDuration: 0)) {
                                                buttonFrame = 40
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.trailing, (buttonFrame-40)/3)
                        
                    }
                    
                }
            }
        }.onAppear() {
            player?.pause()
            isPlaying = false
            loadedWaveForm = false
            songName = ""
            songURL = URL(fileURLWithPath: "")
            imageURL = URL(fileURLWithPath: "")
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Main menu")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
        }
    }
    //MARK: Order parts
    @State private var orderedKitPartsNames: [String] = []
    @State private var newPartName: String = ""
    var orderPartsListView: some View {
        VStack {
            Text("Drag to reorder parts")
                .font(.title)
                .padding(.top, 20)
            ZStack {
                List {
                    ForEach(0..<orderedKitPartsNames.count, id: \.self) { index in
                        ZStack {
                            UnevenRoundedRectangle(topLeadingRadius: orderedKitPartsNames[index] == orderedKitPartsNames.first ? 20 : 2, bottomLeadingRadius: orderedKitPartsNames[index] == orderedKitPartsNames.last ? 20 : 0, bottomTrailingRadius: orderedKitPartsNames[index] == orderedKitPartsNames.last ? 20 : 0, topTrailingRadius: orderedKitPartsNames[index] == orderedKitPartsNames.first ? 20 : 2)
                                .foregroundStyle(Int(hoveringOver) ?? 999 == index ? .ultraThickMaterial : .ultraThinMaterial)
                                .frame(width: 350, height: 30)
                            Text(orderedKitPartsNames[index])
                                .font(.system(size: 20))
                                .frame(height: 30)
                            HStack {
                                Button(action: {
                                    orderedKitPartsNames.remove(at: index)
                                }) {
                                    Circle()
                                        .frame(width: 20)
                                        .foregroundStyle(Color.red.opacity(Int(hoveringOver) ?? 999 == index ? 0.9 : 0))
                                        .overlay() {
                                            Image(systemName: "minus")
                                                .opacity(Int(hoveringOver) ?? 999 == index ? 0.9 : 0)
                                        }
                                }.buttonStyle(.plain)
                                    .padding(.leading, 5)
                                
                                Spacer()
                                
                                Image(systemName: "line.3.horizontal")
                                    .padding(.trailing, 10)
                                    .foregroundStyle(Color.white.opacity(Int(hoveringOver) ?? 999 == index ? 0.6 : 0))
                            }
                        }
                        
                        .onHover() { hover in
                            if hover {
                                hoveringOver = String(index)
                            } else {
                                hoveringOver = ""
                            }
                        }
                        .onAppear() {
                            listIndexes.append(index)
                            isTextFieldFocused = false
                        }
                    }
                    .onMove { source, destination in
                        orderedKitPartsNames.move(fromOffsets: source, toOffset: destination)
                    }
                    .listRowSeparator(.hidden)
                    .listRowInsets(
                        EdgeInsets(top: 0, leading: 0, bottom: 3, trailing: 0)
                    )
                }.listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .environment(\.defaultMinListRowHeight, 33)
                    .frame(maxWidth: 370)
            }
            HStack {
                TextField("Name", text: $newPartName)
                    .focused($isTextFieldFocused)
                    .frame(width: 320)
                    .font(.system(size: 20))
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.center)
                    .onSubmit {
                        isTextFieldFocused = false
                        if !orderedKitPartsNames.contains(newPartName) {
                            orderedKitPartsNames.append(newPartName)
                        }
                    }
                    .background {
                        RoundedRectangle(cornerRadius: 20)
                            .frame(width: 320, height: 30)
                            .foregroundStyle(.ultraThinMaterial)
                    }
                Button(action: {
                    if !orderedKitPartsNames.contains(newPartName) {
                        orderedKitPartsNames.append(newPartName)
                    }
                }) {
                    Circle()
                        .frame(width: 30)
                        .foregroundStyle(.ultraThinMaterial)
                        .overlay() {
                            Image(systemName: "plus")
                                .foregroundStyle(!orderedKitPartsNames.contains(newPartName) ? Color.white.opacity(1) : Color.white.opacity(0.3))
                                .font(.system(size: 20))
                        }
                }.buttonStyle(.plain)
            }.padding(.bottom, 20)
            Button(action: {
                partNumber = 0
                STATE = "trim"
            }) {
                Text("Continue")
                    .font(.system(size: 20))
                    .frame(width: 100, height: 35)
                    .foregroundStyle(Color.white)
                    .clipShape(Capsule())
            }.buttonStyle(.plain)
                .glassEffect(.regular, in: Capsule())
                .padding(.bottom, 20)
        }.toolbar {
            ToolbarItem(placement: .principal) {
                Text("Pick parts")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    player?.pause()
                    isPlaying = false
                    loadedWaveForm = false
                    STATE = "main"
                }) {
                    Image(systemName: "house.fill")
                }
            }
        }
    }
    
    //MARK: TrimSlider
    @State private var trimingWithTextField: String = "none"
    @State private var trimThumbSizeMultiplier: CGFloat = 1
    @FocusState private var isTextFieldFocused: Bool
    func trimSlider() -> some View {
        ZStack {
            HStack(spacing: 0) {
                ForEach(0..<waveform.count, id: \.self) { index in
                    let maxHeight: CGFloat = 40
                    RoundedRectangle(cornerRadius: 8)
                        .frame(width: 3, height: maxHeight*waveform[index])
                }
            }
            RangeSlider(range: $range)
                .frame(width: 780, height: 50)
                .rangeSliderStyle(
                    HorizontalRangeSliderStyle(
                        track:
                            HorizontalRangeTrack(
                                view: Rectangle(),
                                mask:
                                    Rectangle().foregroundColor(.white.opacity(0.1))
                            )
                            .background(RoundedRectangle(cornerRadius: 9).foregroundColor(Color.black.opacity(0.2)))
                            .frame(height: 40),
                        lowerThumb: UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 9, bottomTrailingRadius: 0, topTrailingRadius: 0).foregroundColor(.white)
                            .overlay() {
                                Image(systemName: "chevron.compact.left")
                                    .font(.system(size: 30))
                                    .foregroundStyle(hoveringOver == "lowerTrimThumb" ? Color.black.opacity(0.6) : Color.white)
                            }
                            .onHover() { hover in
                                if hover {
                                    hoveringOver = "lowerTrimThumb"
                                } else {
                                    hoveringOver = ""
                                }
                            },
                        upperThumb: UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 9, topTrailingRadius: 9).foregroundColor(.white)
                            .overlay() {
                                Image(systemName: "chevron.compact.right")
                                    .font(.system(size: 30))
                                    .foregroundStyle(hoveringOver == "upperTrimThumb" ? Color.black.opacity(0.6) : Color.white)
                            }
                            .onHover() { hover in
                                if hover {
                                    hoveringOver = "upperTrimThumb"
                                } else {
                                    hoveringOver = ""
                                }
                            },
                        lowerThumbSize: CGSize(width: 15, height: 40),
                        upperThumbSize: CGSize(width: 15, height: 40),
                        options: .forceAdjacentValue
                    )
                )
                .onChange(of: range) {
                    startTrim = String(format: "%.3f", range.lowerBound*Double(songsDurations[songsDurations.count - 1]))
                    endTrim = String(format: "%.3f", range.upperBound*Double(songsDurations[songsDurations.count - 1]))
                    
                    if Float(startTrim) ?? 0.0 == 0.0 {
                        previewStart = -1
                    } else {
                        previewStart = Float(range.lowerBound*Double(songsDurations[songsDurations.count - 1]))
                    }
                    if Float(endTrim) ?? 0.0 == 0.0 {
                        previewEnd = -1
                    } else {
                        previewEnd = Float(range.upperBound*Double(songsDurations[songsDurations.count - 1]))
                    }
                    
                }
                .onAppear() {
                    print("Range: 0.0 ... \(range.upperBound)")
                    //range = 0.0...Double(songsDurations[songsDurations.count - 1])
                }
            ValueSlider(value: $currentTime,
                        in: 0.0...songsDurations[0],
                        onEditingChanged: { editing in
                            isEditing = editing
                            if !isEditing {
                                player?.currentTime = TimeInterval(currentTime)
                            }
                        }
                )
                .frame(width: 760, height: 40)
                .valueSliderStyle(
                    HorizontalValueSliderStyle(
                        track:
                            HorizontalTrack(
                                view: Rectangle()
                                    .foregroundColor(.clear),
                                mask: Rectangle()
                                
                            )
                            .frame(height: 8)
                            .background(
                                Rectangle()
                                    .foregroundColor(.clear)
                            ),
                        
                        thumb: Capsule()
                                .foregroundColor(isPlaying ?? false ? .white : .black.opacity(0.7))
                                .onHover() { hover in
                                    if hover {
                                        hoveringOver = "trimStatus"
                                        withAnimation(.easeOut(duration: 0.2)) {
                                            trimThumbSizeMultiplier = 1.5
                                        }
                                    } else {
                                        hoveringOver = ""
                                        withAnimation(.easeOut(duration: 0.2)) {
                                            trimThumbSizeMultiplier = 1.0
                                        }
                                    }
                                },
                        
                        thumbSize: CGSize(width: 3*(pow(trimThumbSizeMultiplier, 2)), height: 40*trimThumbSizeMultiplier),
                        
                    )
                )
                
                
                
            Group {
                if isPlaying == false {
                    Button(action: {
                        player?.play()
                        if Float(player?.currentTime ?? 0.0) < previewStart {
                            player?.currentTime = TimeInterval(previewStart)
                        }
                        
                        
                        //player?.currentTime = TimeInterval(0.0)
                        
                        isPlaying = player?.isPlaying
                        print("previewEnd - 0.1 = \(previewEnd - 0.1) and is less?: \(currentTime >= previewEnd - 0.1) than \(currentTime)")
                        print("previewStart = \(previewStart) and passed?: \(previewStart != -1)")
                        if previewStart != -1 {
                            if currentTime >= previewEnd - 0.1 {
                                player?.currentTime = TimeInterval(previewStart)
                            }
                        } else {
                            player?.currentTime = 0.0
                        }
                        
                        
                        endAudioAt = previewEnd
                    }) {
                        RoundedRectangle(cornerRadius: 9)
                            .frame(width: 40, height: 40)
                            .foregroundStyle(.ultraThickMaterial)
                            .overlay() {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 20))
                            }
                    }.buttonStyle(.plain)
                } else if isPlaying == true {
                    Button(action: {
                        player?.pause()
                        isPlaying = player?.isPlaying
                        print("paused")
                        print(player?.isPlaying ?? "idk")
                    }) {
                        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 9, topTrailingRadius: 9)
                            .frame(width: 40, height: 40)
                            .foregroundStyle(.ultraThickMaterial)
                            .overlay() {
                                Image(systemName: "pause.fill")
                                    .font(.system(size: 20))
                            }
                    }.buttonStyle(.plain)
                    Button(action: {
                        player?.currentTime = TimeInterval(previewStart)
                    }) {
                        UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 9, bottomTrailingRadius: 0, topTrailingRadius: 0)
                            .frame(width: 40, height: 40)
                            .foregroundStyle(.ultraThickMaterial)
                            .overlay() {
                                Image(systemName: "memories")
                                    .font(.system(size: 20))
                            }
                    }.buttonStyle(.plain)
                        .padding(.trailing, 80)
                } else {
                    Button(action: {
                        do {
                            player = try AVAudioPlayer(contentsOf: songURL)
                            player?.play()
                            
                            isPlaying = player?.isPlaying
                            
                            currentTime = Float(player?.currentTime ?? 0.67)
                            if previewStart == -1 {
                                player?.currentTime = TimeInterval(0.0)
                                currentTime = Float(player?.currentTime ?? 0.67)
                            } else {
                                player?.currentTime = TimeInterval(previewStart)
                                print("player?.currentTime set to \(previewStart) and is now \(player?.currentTime, default: "default")")
                            }
                            if previewEnd == -1 {
                                duration = Float(player?.duration ?? 0.67)
                            } else {
                                duration = previewEnd - previewStart
                                endAudioAt = previewEnd
                            }
                            
                        }
                        catch {
                            print("something went wrong")
                        }
                    }) {
                        RoundedRectangle(cornerRadius: 9)
                            .frame(width: 40, height: 40)
                            .foregroundStyle(.ultraThickMaterial)
                            .overlay() {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 20))
                            }
                    }.buttonStyle(.plain)
                    
                }
            }.padding(.trailing, 820)
            if trimingWithTextField != "start" {
                Button(action: {
                    print(trimingWithTextField)
                    trimingWithTextField = "start"
                    isTextFieldFocused = true
                }) {
                    Text(String(format: "%.2f", range.lowerBound*Double(songsDurations[songsDurations.count - 1])))
                        .padding(.top, 70)
                        .font(.system(size: 15, weight: .regular, design: .monospaced))
                    
                }.buttonStyle(.plain)
                    .offset(x: 750 * CGFloat(range.lowerBound) - 380)
            }
            if trimingWithTextField != "end" {
                Button(action: {
                    print(trimingWithTextField)
                    trimingWithTextField = "end"
                    isTextFieldFocused = true
                }) {
                    if range.upperBound - range.lowerBound <= 0.085 {
                        Text(String(format: "%.2f", range.upperBound*Double(songsDurations[songsDurations.count - 1])))
                            .padding(.bottom, 70)
                            .font(.system(size: 15, weight: .regular, design: .monospaced))
                    } else {
                        Text(String(format: "%.2f", range.upperBound*Double(songsDurations[songsDurations.count - 1])))
                            .padding(.top, 70)
                            .font(.system(size: 15, weight: .regular, design: .monospaced))
                    }
                }.buttonStyle(.plain)
                    .offset(x: 750 * CGFloat(range.upperBound) - 370)

                Text(String(format: "%.2f", (range.upperBound - range.lowerBound)*Double(songsDurations[songsDurations.count - 1])))
                    .padding(.leading, 860)
                    .font(.system(size: 15, weight: .regular, design: .monospaced))
            }
            
            if trimingWithTextField == "start" {
                TextField("", text: $startTrim)
                    .onChange(of: startTrim) { _, newValue in
                        startTrim = newValue.filter { $0.isNumber || $0 == "."}
                    }
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        if Float(startTrim)! > songsDurations[0] {
                            startTrim = String(songsDurations[0])
                        }
                        isTextFieldFocused = false
                        print("Submited \(startTrim)")
                        print("\(Double(startTrim)!) <> \(range.upperBound)")
                        if Double(startTrim)! <= range.upperBound*Double(songsDurations[0]) {
                            range = (Double(startTrim)!/Double(songsDurations[0])...range.upperBound)
                        }
                        trimingWithTextField = "none"
                    }
                    .frame(width: 50)
                    .padding(.top, 70)
                    .offset(x: 750 * CGFloat(range.lowerBound) - 380)
                    .font(.system(size: 15, weight: .regular, design: .monospaced))
                    .textFieldStyle(.plain)
            }
            if trimingWithTextField == "end" {
                TextField("", text: $endTrim)
                    .onChange(of: endTrim) { _, newValue in
                        endTrim = newValue.filter { $0.isNumber || $0 == "."}
                    }
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        if Float(endTrim)! > songsDurations[0] {
                            endTrim = String(songsDurations[0])
                        }
                        isTextFieldFocused = false
                        if range.lowerBound*Double(songsDurations[0]) <= Double(endTrim)! {
                            range = range.lowerBound...(Double(endTrim)!/Double(songsDurations[0]))
                        }
                        print("Submited \(endTrim)")
                        trimingWithTextField = "none"
                    }
                    .frame(width: 50)
                    .padding(.top, range.upperBound - range.lowerBound <= 0.085 ? -40 : 70)
                    .offset(x: 750 * CGFloat(range.upperBound) - 370)
                    .font(.system(size: 15, weight: .regular, design: .monospaced))
                    .textFieldStyle(.plain)
            }
        }.padding(.top, 200)
    }
    //MARK: Start menu
    var startMenuView: some View {
        ZStack {
            Button(action: {
                importType = .image
                doFileImporter = true
            }) {
                ZStack {
                    if imageURL != URL(fileURLWithPath: "") {
                        if let nsImage = loadImage(from: imageURL) {
                            Image(nsImage: nsImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 150, height: 150)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                            
                        }
                    } else {
                        RoundedRectangle(cornerRadius: 18)
                            .foregroundStyle(Color.blue)
                            .frame(width: 150, height: 150)
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 80))
                    }
                    Text("Choose thumbnail")
                        .padding(.top, 180)
                }
            }.buttonStyle(.plain)
                .padding(.bottom, 180)
            
            TextField("Kit name", text: $songName)
                .frame(width: 150)
                .font(.system(size: 15))
                .multilineTextAlignment(.center)
                //.textFieldStyle(.plain)
            if songURL == URL(fileURLWithPath: "") {
                Button("Select song...") {
                    print(songURL)
                    importType = .audio
                    doFileImporter = true
                }.padding(.top, 100)
            } else {
                Button("Change song...") {
                    print(songURL)
                    importType = .audio
                    doFileImporter = true
                }.padding(.top, 100)
            }
            
            if songURL != URL(fileURLWithPath: "") {
                Text(songURL.absoluteString)
                    .padding(.top, 50)
            }
            VStack {
                Spacer()
                Text(disabledMessage)
                if songName == "" || songURL == URL(fileURLWithPath: "") {//&& imageURL != URL(fileURLWithPath: "") {
                    Button("Continue") {
                        disabledMessage = "You need to select the name and file."
                    }.buttonStyle(.glass)
                        .padding(.bottom, 20)
                } else {
                    Button("Continue") {
                        
                        kitNames.append(songName)
                        kitSongURLs.append(songURL)
                        kitImageURLs.append(imageURL)
                        print("Song URL: \(songURL)")
                        Task {
                            do {
                                player = try AVAudioPlayer(contentsOf: songURL)
                                print("Setting range to 0.0 ... \(Double(player?.duration ?? 0.67))")
                                range = 0.0...1
                                songsDurations.append(Float(player?.duration ?? 0.67))
                                print(player?.duration ?? "Err loading duration")
                            } catch {
                                print("Failed to load duration: \\(error)")
                            }
                            print("Songs Durations \(songsDurations)")
                            partNumber = 0
                            STATE = "order"
                        }
                        do {
                            waveform = try makeWaveform(from: songURL)
                            print(waveform)
                        } catch {
                            print("error making waveform")
                        }

                    }.buttonStyle(.glassProminent)
                        .padding(.bottom, 20)
                }
            }
            //MARK: File Importer
        }.fileImporter(isPresented: $doFileImporter, allowedContentTypes: [importType], allowsMultipleSelection: false) { result in
            if importType == .audio {
                print("Result: \(result)")
                switch result {
                case .success(let urls):
                    guard let url = urls.first else {
                        print("no file selected")
                        return
                    }
                    print("URL: \(url)")
                    songURL = url
                    
                case .failure(_):
                    print("error selecting file")
                }
            } else if importType == .image {
                print("Result: \(result)")
                switch result {
                case .success(let urls):
                    guard let url = urls.first else {
                        print("no file selected")
                        return
                    }
                    print("URL: \(url)")
                    imageURL = url
                
                case .failure(_):
                    print("error selecting file")
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Pick a song to start")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
            
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    player?.pause()
                    isPlaying = false
                    loadedWaveForm = false
                    songName = ""
                    songURL = URL(fileURLWithPath: "")
                    imageURL = URL(fileURLWithPath: "")
                    STATE = "main"
                }) {
                    Image(systemName: "house.fill")
                }
            }

        }
    }
    func loadImage(from url: URL?) -> NSImage? {
        guard let url else {return nil}
        let start = url.startAccessingSecurityScopedResource()
        defer {
            if start {url.stopAccessingSecurityScopedResource()}
        }
        guard let data = try? Data(contentsOf: url) else {return nil}
        return NSImage(data: data)
    }
    
    @State private var waveform: [CGFloat] = []
    func makeWaveform(from url: URL, barCount: Int = 250) throws -> [CGFloat] {
        let audioFile = try AVAudioFile(forReading: url)
        let frameCount = Int(audioFile.length)

        guard frameCount > 0 else { return [] }

        let format = audioFile.processingFormat
        let chunkSize: AVAudioFrameCount = 8192

        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: chunkSize
        ), let channelData = buffer.floatChannelData else {
            return []
        }

        let channelCount = Int(format.channelCount)
        var peaks = [Float](repeating: 0, count: barCount)
        var framesProcessed = 0

        while framesProcessed < frameCount {
            let framesToRead = AVAudioFrameCount(
                min(8192, frameCount - framesProcessed)
            )

            try audioFile.read(into: buffer, frameCount: framesToRead)

            let framesRead = Int(buffer.frameLength)
            if framesRead == 0 { break }

            for frame in 0..<framesRead {
                let absoluteFrame = framesProcessed + frame
                let barIndex = min(
                    barCount - 1,
                    absoluteFrame * barCount / frameCount
                )

                for channel in 0..<channelCount {
                    let sample = abs(channelData[channel][frame])
                    peaks[barIndex] = max(peaks[barIndex], sample)
                }
            }

            framesProcessed += framesRead
        }

        let highestPeak = peaks.max() ?? 0

        guard highestPeak > 0 else {
            return peaks.map { _ in 0 }
        }

        return peaks.map { CGFloat($0 / highestPeak) }
    }
    //MARK: Trimming
    @AppStorage("kitsTrimms") private var kitsTrimms: [trimKey: trimValues] = [:]
    
    @State private var partNumber: Int = 0
    let kitPartsNames: [String] = ["Main Menu", "Match Start", "Choose Team", "RoundStart", "Round Won", "Round Lost", "Match End", "Action", "Bomb Planted", "Bomb 10 Seconds Countdown", "Round 10 Seconds Countdown", "Death Camera", "MVP Anthem Var 1", "MVP Anthem Var 2"]
    let kitPartsHints: [String] = ["This will play in the lobby when not playing any match.", "This will play when the match begins, while the game loads.", "This will play while player chooses teams on the start of a match.", "This will play on the start of every round.", "This will play when your team wins a round and the MVP doesn's have a Music kit.", "This will play when your team loses a round and the MVP doesn's have a Music kit.", "This will play when the match ends.", "This will play when freeze time ends and action begins.", "This will play after the bomb has been planted.", "This will start playing 10 seconds before the bomb explodes.", "This will start playing 10 seconds before the round ends.", "This will play after the player dies and views the death camera.", "This will play when the player is MVP.", "This will play when the player is MVP."]
    
    @State private var songsDurations: [Float] = []
    
    @State private var trimming: String = "Main Menu"
    @State private var startTrim: String = "0.0"
    @State private var endTrim: String = "0.0"
    
    @State private var previewStart: Float = 0.0
    @State private var previewEnd: Float = 0.0
    
    @State private var isEditingSlider: Bool = false
    var trimSongView: some View {
        ZStack {
            VStack {
                Text(orderedKitPartsNames[partNumber])
                    .font(.title)
                    .padding(.top, 160)
                Text(kitPartsHints[partNumber])
                Spacer()
            }
            
            trimSlider()
                .padding(.bottom, 200)
            
            if !isChoosingToEdit {
                HStack(spacing: 0) {
                    if partNumber > 0 {
                        Button(action: {
                            partNumber -= 1
                            let start = kitsTrimms[trimKey(id: kitID, kitPart: orderedKitPartsNames[partNumber])]?.startTrim ?? 0.0
                            let end = kitsTrimms[trimKey(id: kitID, kitPart: orderedKitPartsNames[partNumber])]?.endTrim ?? 0.0
                            player?.stop()
                            previewStart = start
                            previewEnd = end
                            startTrim = String(format: "%.2f", start)
                            endTrim = String(format: "%.2f", end)
                            range = Double(start/songsDurations[0])...Double(end/songsDurations[0])
                        }) {
                            ZStack {
                                Circle()
                                    .foregroundStyle(Color.black.opacity(0.0000001))
                                    .frame(width: 25, height: 25)
                                Image(systemName: "chevron.backward")
                                    .font(.system(size: 20))
                                    .frame(width: 30, height: 35)
                            }
                        }
                        
                        Rectangle()
                            .frame(width: 1, height: 20)
                    }
                    Button(action: {
                        player?.stop()
                        kitsTrimms[trimKey(id: kitID, kitPart: orderedKitPartsNames[partNumber])] = trimValues(startTrim: previewStart, endTrim: previewEnd)
                        if partNumber == orderedKitPartsNames.count-1 {
                            STATE = ""
                        } else {
                            partNumber += 1
                            if let values = kitsTrimms[trimKey(id: kitID, kitPart: orderedKitPartsNames[partNumber])] {
                                let start = values.startTrim
                                let end = values.endTrim
                                player?.stop()
                                previewStart = start
                                previewEnd = end
                                startTrim = String(format: "%.2f", start)
                                endTrim = String(format: "%.2f", end)
                                range = Double(start/songsDurations[0])...Double(end/songsDurations[0])
                            } else {
                                previewStart = 0.0
                                previewEnd = songsDurations[0]
                                startTrim = "0.0"
                                endTrim = String(format: "%.2f", songsDurations[0])
                                range = 0.0...1.0
                            }
                        }
                    }) {
                        Text("Continue")
                            .font(.system(size: 20))
                            .frame(width: 100, height: 35)
                            .foregroundStyle(Color.white)
                            .clipShape(Capsule())
                    }
                    
                }.buttonStyle(.plain)
                    .glassEffect(.regular, in: Capsule())
                    .padding(.top, 200)
            } else {
                HStack(spacing: 0) {
                    Button(action: {
                        player?.stop()
                        STATE = ""
                    }) {
                        Text("Cancle")
                            .font(.system(size: 20))
                            .frame(width: 80, height: 35)
                            .foregroundStyle(Color.white)
                            .clipShape(Capsule())
                    }
                    Rectangle()
                        .frame(width: 1, height: 20)
                    Button(action: {
                        player?.stop()
                        kitsTrimms[trimKey(id: kitID, kitPart: orderedKitPartsNames[partNumber])] = trimValues(startTrim: previewStart, endTrim: previewEnd)
                        STATE = ""
                    }) {
                        Text("Save")
                            .font(.system(size: 20))
                            .frame(width: 60, height: 35)
                            .foregroundStyle(Color.white)
                            .clipShape(Capsule())
                    }
                }.buttonStyle(.plain)
                    .glassEffect(.regular, in: Capsule())
                    .padding(.top, 200)
            }
        }.onAppear() {
            songName = ""
            songURL = URL(fileURLWithPath: "")
            imageURL = URL(fileURLWithPath: "")
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Trim song")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
        }
    }
    
    //MARK: Add trim
    @State private var customKitPartName: String = ""
    @State private var listIndexes: [Int] = []
    @State private var pickedCustomPartName: Bool = false
    var addTrimView: some View {
        ZStack {
            if !pickedCustomPartName {
                VStack {
                    Text("Pick a part name:")
                        .font(.title)
                        .foregroundStyle(Color.white)
                    VStack(alignment: .center, spacing: 3) {
                        ForEach(0..<kitPartsNames.count, id: \.self) { index in
                            if let values = kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[index])] {
                                if values.endTrim == 0.0 {
                                    Button( action: {
                                        isTextFieldFocused = false
                                        customKitPartName = kitPartsNames[index]
                                    }) {
                                        ZStack {
                                            UnevenRoundedRectangle(topLeadingRadius: index == listIndexes.min() ? 20 : 2, bottomLeadingRadius: index == listIndexes.max() ? 20 : 0, bottomTrailingRadius: index == listIndexes.max() ? 20 : 0, topTrailingRadius:  index == listIndexes.min() ? 20 : 2)
                                                .foregroundStyle(Color.gray.opacity(Int(hoveringOver) ?? 999 == index ? 0.2 : 0.1))
                                                .frame(width: 350, height: 30)
                                            Text(kitPartsNames[index])
                                                .font(.system(size: 20))
                                                .frame(height: 30)
                                        }
                                        
                                    }.buttonStyle(.plain)
                                        .onHover() { hover in
                                            if hover {
                                                hoveringOver = String(index)
                                            } else {
                                                hoveringOver = ""
                                            }
                                        }
                                        .onAppear() {
                                            listIndexes.append(index)
                                            isTextFieldFocused = false
                                        }
                                }
                            }
                        }
                    }.background() {
                        RoundedRectangle(cornerRadius: 26)
                            .foregroundStyle(.ultraThinMaterial)
                            .frame(width: 362, height: CGFloat(listIndexes.count*33)+8)
                    }
                    Text("Or make your own:")
                        .font(.title)
                        .foregroundStyle(Color.white)
                        .padding(.top, 15)
                    TextField("Name", text: $customKitPartName)
                        .focused($isTextFieldFocused)
                        .frame(width: 350)
                        .font(.system(size: 20))
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.center)
                        .onSubmit {
                            isTextFieldFocused = false
                        }
                    Spacer()
                }.padding(.top, 50)
                VStack {
                    Spacer()
                    
                    HStack(spacing: 0) {
                        Button(action: {
                            customKitPartName = ""
                            listIndexes.removeAll()
                            STATE = ""
                        }) {
                            ZStack {
                                Capsule()
                                    .frame(width: 75, height: 25)
                                    .foregroundStyle(Color.gray.opacity(hoveringOver == "cancel" ? 0.12 : 0))
                                Text("Cancel")
                                    .font(.system(size: 20))
                                    .frame(width: 85, height: 35)
                                    .foregroundStyle(customKitPartName != "" ? Color.white : Color.gray)
                                    .clipShape(Capsule())
                            }
                        }.onHover() { hover in
                            if hover {
                                hoveringOver = "cancel"
                            } else {
                                hoveringOver = ""
                            }
                        }
                        Rectangle()
                            .frame(width: 1, height: 20)
                        Button(action: {
                            if customKitPartName != "" {
                                Task {
                                    do {
                                        player = try AVAudioPlayer(contentsOf: songURL)
                                        print("Setting range to 0.0 ... \(Double(player?.duration ?? 0.67))")
                                        range = 0.0...1
                                        songsDurations.append(Float(player?.duration ?? 0.67))
                                        print(player?.duration ?? "Err loading duration")
                                    } catch {
                                        print("Failed to load duration: \\(error)")
                                    }
                                    print("Songs Durations \(songsDurations)")
                                    range = 0...1
                                    pickedCustomPartName = true
                                }
                                do {
                                    waveform = try makeWaveform(from: songURL)
                                    print(waveform)
                                } catch {
                                    print("error making waveform")
                                }
                                
                            }
                        }) {
                            ZStack {
                                Capsule()
                                    .frame(width: 90, height: 25)
                                    .foregroundStyle(Color.gray.opacity(hoveringOver == "continue" ? 0.12 : 0))
                                Text("Continue")
                                    .font(.system(size: 20))
                                    .frame(width: 100, height: 35)
                                    .foregroundStyle(customKitPartName != "" ? Color.white : Color.gray)
                                    .clipShape(Capsule())
                            }
                        }.onHover() { hover in
                            if hover {
                                hoveringOver = "continue"
                            } else {
                                hoveringOver = ""
                            }
                        }
                    }.buttonStyle(.plain)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.bottom, 50)
                }
            } else {
                
                trimSlider()
                    .offset(y: -150)
                Button(action: {
                    player?.stop()
                    kitsTrimms[trimKey(id: kitID, kitPart: customKitPartName)] = trimValues(startTrim: previewStart, endTrim: previewEnd)
                    STATE = "main"
                }) {
                    Text("Continue")
                        .font(.system(size: 20))
                        .frame(width: 100, height: 35)
                        .foregroundStyle(customKitPartName != "" ? Color.white : Color.gray)
                        .clipShape(Capsule())
                }.buttonStyle(.plain)
                    .glassEffect(.regular, in: Capsule())
                    .padding(.top, 50)
            }
        }.toolbar {
            ToolbarItem(placement: .principal) {
                Text(pickedCustomPartName ? "Trim song" : "Choose name")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
        }

    }
     
    //MARK: Editing Kit Cover
    
    var editingKitView: some View {
        ZStack {
            Button(action: {
                importType = .image
                doFileImporter = true
            }) {
                ZStack {
                    if let nsImage = loadImage(from: imageURL) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 150)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        
                    } else {
                        if let nsImage = loadImage(from: kitImageURLs[kitID]) {
                            Image(nsImage: nsImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 150, height: 150)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        } else {
                            RoundedRectangle(cornerRadius: 18)
                                .foregroundStyle(Color.blue)
                                .frame(width: 150, height: 150)
                            Image(systemName: "photo.badge.plus")
                                .font(.system(size: 80))
                        }
                    }
                    
                    //Text("Choose thumbnail")
                    //    .padding(.top, 180)
                }
            }.buttonStyle(.plain)
                .padding(.bottom, 200)
            TextField("Kit name", text: $songName)
                .frame(width: 150)
                .onAppear() {songName = kitNames[kitID]}
            HStack {
                Button(action: {
                    STATE = "main"
                    isEditingKits = false
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 20))
                }.buttonStyle(.glass)
                Button(action: {
                    kitImageURLs[kitID] = imageURL
                    kitNames[kitID] = songName
                    STATE = "main"
                    isEditingKits = false
                }) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 20))
                }.buttonStyle(.glassProminent)
            }.padding(.top, 250)
            //Text("editing: \(kitID) url: \(imageURL)")
        }.fileImporter(isPresented: $doFileImporter, allowedContentTypes: [.image], allowsMultipleSelection: false) { result in
            print("Result: \(result)")
            switch result {
            case .success(let urls):
                guard let url = urls.first else {
                    print("no file selected")
                    return
                }
                print("URL: \(url)")
                imageURL = url
            
            case .failure(_):
                print("error selecting file")
            }
        
        }
        .toolbar() {
            ToolbarItem(placement: .principal) {
                HStack {
                    Image(systemName: "pencil")
                        .font(.system(size: 25))
                    Text("Editing \(kitNames[kitID])")
                        .font(.system(size: 25, weight: .bold, design: .default))
                }
            }.sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    player?.pause()
                    isPlaying = false
                    loadedWaveForm = false
                    STATE = "main"
                }) {
                    Image(systemName: "house.fill")
                }
            }
        }
        
    }
    //MARK: Deleting kit
    
    var deletingKitView: some View {
        ZStack {
            VStack {
                if let nsImage = loadImage(from: kitImageURLs[kitID]) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 150, height: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .foregroundStyle(Color.gray)
                            .frame(width: 150, height: 150)
                        Image(systemName: "photo")
                            .font(.system(size: 80))
                    }
                }
                Text(kitNames[kitID])
                    .font(.system(size: 15))
            }
            VStack {
                Text("Confirm deletion")
                    .font(.title)
                    .padding(.top, 50)
                Text("This action cannot be undone.")
                Spacer()
            }
            VStack {
                HStack(spacing: 0) {
                    Button(action: {
                        STATE = "main"
                        isDeletingKits = false
                    }) {
                        UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20, bottomTrailingRadius: 0, topTrailingRadius: 0)
                            .opacity(0)
                            .frame(width: buttonFrame, height: 45)
                            .overlay() {
                                ZStack {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 20))
                                        .offset(x: -0.5*(buttonFrame-40))
                                        .opacity(1-(buttonFrame-80)/20)
                                    Image(systemName: "chevron.left")
                                        .foregroundStyle(Color.blue)
                                        .font(.system(size: 20))
                                        .offset(x: -0.5*(buttonFrame-40))
                                        .opacity((buttonFrame-80)/20)
                                }
                            }
                            .background {
                                Capsule()
                                    .frame(width: buttonFrame-10, height: 35)
                                    .foregroundStyle(Color.gray.opacity(hoveringOver == "cancel" ? (buttonFrame-80)/200 : 0))
                            }
                    }.buttonStyle(.plain)
                        .onHover() { hover in
                            if hover {
                                hoveringOver = "cancel"
                            } else {
                                hoveringOver = ""
                            }
                        }
                        .overlay() {
                            Text("Cancel")
                                .font(.system(size: 15))
                                .opacity((buttonFrame-80)/20)
                                .offset(x: 10)
                                .allowsHitTesting(false)
                        }
                    
                    Rectangle()
                        .frame(width: 1, height: 20)
                        .opacity(0.4)
                    
                    Button(action: {
                        print("DELETING \(kitNames[kitID])")
                        print(kitNames)
                        print(kitSongURLs)
                        print(songsDurations)
                        print(kitImageURLs)
                        print("------------------filtered--------------------")
                        print(kitsTrimms.filter{ $0.key.id == kitID })
                        print("-----------------all---------------------")
                        print(kitsTrimms)
                        print("-*--*--*--*--*--*--*--*--*--*--*DELETING*--*--*--*--*--*--*--*--*--*--*-")
                        
                        kitsTrimms = kitsTrimms.filter { $0.key.id != kitID }
                        kitNames.remove(at: kitID)
                        kitSongURLs.remove(at: kitID)
                        //songsDurations.remove(at: kitID)
                        kitImageURLs.remove(at: kitID)
                        STATE = "main"
                        isDeletingKits = false
                        
                        print("-----------------all---------------------")
                        print(kitsTrimms)
                        print("------------------filtered--------------------")
                        print(kitsTrimms.filter{ $0.key.id == kitID })
                        print("--------------------------------------")
                        print(kitNames)
                        print(kitSongURLs)
                        print(songsDurations)
                        print(kitImageURLs)
                    }) {
                        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 20, topTrailingRadius: 20)
                            .opacity(0)
                            .frame(width: buttonFrame+10, height: 45)
                            .overlay() {
                                ZStack {
                                    Image(systemName: "trash")
                                        .font(.system(size: 20))
                                        .offset(x: 0.5*(buttonFrame-40))
                                        .opacity(1-(buttonFrame-80)/20)
                                    Image(systemName: "trash")
                                        .foregroundStyle(Color.red)
                                        .font(.system(size: 20))
                                        .offset(x: 0.5*(buttonFrame-40))
                                        .opacity((buttonFrame-80)/20)
                                }
                            }
                            .background {
                                Capsule()
                                    .frame(width: buttonFrame, height: 35)
                                    .foregroundStyle(Color.gray.opacity(hoveringOver == "trash" ? (buttonFrame-80)/200 : 0))
                            }
                    }.buttonStyle(.plain)
                        .onHover() { hover in
                            if hover {
                                hoveringOver = "trash"
                            } else {
                                hoveringOver = ""
                            }
                        }
                        .overlay() {
                            Text("Delete")
                                .font(.system(size: 15))
                                .opacity((buttonFrame-40)/60)
                                .offset(x: -15)
                                .allowsHitTesting(false)
                        }
                    
                }.glassEffect(.regular, in: Capsule())
                    .padding(.top, 300)
                    .onHover() { hover in
                        if hover {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7, blendDuration: 0)) {
                                buttonFrame = 100
                            }
                        } else {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.5, blendDuration: 0)) {
                                buttonFrame = 40
                            }
                        }
                    }
            }
            
        }
        .toolbar() {
            ToolbarItem(placement: .principal) {
                HStack {
                    Image(systemName: "trash")
                        .font(.system(size: 20))
                    Text("Deleting \(kitNames[kitID])")
                        .font(.system(size: 25, weight: .bold, design: .default))
                }
            }.sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    player?.pause()
                    isPlaying = false
                    STATE = "main"
                }) {
                    Image(systemName: "house.fill")
                }
            }
        }
    }
    
    //MARK: Audio controls
    @State private var isPlaying: Bool? = nil
    @State private var currentTime: Float = 0.0
    @State private var duration: Float = 0.0
    @State private var isEditing: Bool = false
    func getCurrentTimeString() -> String{
        let s = Int(player?.currentTime ?? 0)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
    func getCroppedTimeString(startTime: Float) -> String {
        let s = Int(player?.currentTime ?? 0) - Int(startTime)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
    func getDurationString() -> String{
        let s = Int(player?.duration ?? 0)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
    func getCroppedDurationString(startTime: Float, endTime: Float) -> String {
        let s = Int(endTime) - Int(startTime)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
    
    @State private var endAudioAt: Float = -1
    @State private var playingPlayID: Int = -1
    @State private var placeholderVar: Double = 0.0
    func audioControls(url: URL, start: Float, end: Float, playID: Int, isTrimming: Bool) -> some View {
        ZStack {
            HStack {
                if isPlaying == false {
                    Button(action: {
                        player?.play()
                        if Float(player?.currentTime ?? 0.0) < start {
                            player?.currentTime = TimeInterval(start)
                        }
                        
                        if playingPlayID != playID {
                            player?.currentTime = TimeInterval(0.0)
                            if start != -1 && !isTrimming {
                                player?.currentTime = TimeInterval(start)
                            }
                        }
                        playingPlayID = playID
                        isPlaying = player?.isPlaying
                        
                        if start != -1 && currentTime >= end {
                            player?.currentTime = TimeInterval(start)
                        }
                        
                        
                        endAudioAt = end
                    }) {
                        Image(systemName: "play.fill")
                    }
                } else if isPlaying == true && playingPlayID == playID {
                    Button(action: {
                        player?.pause()
                        isPlaying = player?.isPlaying
                        print("paused")
                        print(player?.isPlaying ?? "idk")
                    }) {
                        Image(systemName: "pause.fill")
                    }
                } else {
                    Button(action: {
                        do {
                            player = try AVAudioPlayer(contentsOf: url)
                            player?.play()
                            
                            playingPlayID = playID
                            isPlaying = player?.isPlaying
                            
                            currentTime = Float(player?.currentTime ?? 0.67)
                            if start == -1 {
                                player?.currentTime = TimeInterval(0.0)
                                currentTime = Float(player?.currentTime ?? 0.67)
                            } else {
                                player?.currentTime = TimeInterval(start)
                                print("player?.currentTime set to \(start) and is now \(player?.currentTime, default: "default")")
                            }
                            if end == -1 {
                                duration = Float(player?.duration ?? 0.67)
                            } else {
                                duration = end - start
                                endAudioAt = end
                            }
                            
                        }
                        catch {
                            print("something went wrong")
                        }
                    }) {
                        Image(systemName: "play.fill")
                    }
                }
                if !isTrimming {
                    if playingPlayID == playID {
                        if start == -1 {
                            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                                Text(getCurrentTimeString())
                                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                            }
                        } else {
                            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                                Text(getCroppedTimeString(startTime: start))
                                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                            }
                        }
                    } else {
                        Text("00:00")
                            .font(.system(size: 12, weight: .regular, design: .monospaced))
                    }
                } else { Text("00:00").opacity(0.0001) }
                if playingPlayID == playID {
                    if start == -1 {
                        Slider(
                            value: $currentTime,
                            in: 0...Float(player?.duration ?? 10000),
                            onEditingChanged: { editing in
                                isEditing = editing
                                player?.currentTime = TimeInterval(currentTime)
                            }
                        ).frame(width: 200)
                    } else {
                        Slider(
                            value: $currentTime,
                            in: start...end,
                            onEditingChanged: { editing in
                                isEditing = editing
                                player?.currentTime = TimeInterval(currentTime)
                            }
                        ).frame(width: 200)
                    }
                } else {
                    Slider(value: $placeholderVar, in: 0...1).frame(width: 200)
                }
                if !isTrimming {
                    if playingPlayID == playID {
                        if start == -1 {
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                Text(getDurationString())
                                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                            }
                        } else {
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                Text(getCroppedDurationString(startTime: start, endTime: end))
                                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                            }
                        }
                    } else {
                        Text("00:00")
                            .font(.system(size: 12, weight: .regular, design: .monospaced))
                    }
                } else { Text("00:00").opacity(0.00001) }
            }
        }//.background(Color.gray.opacity(0.2))
        .clipShape(Capsule())
    }
}

extension Array: @retroactive RawRepresentable where Element: Codable {
    public init?(rawValue: String) {
        guard let data = rawValue.data(using: .utf8),
              let result = try? JSONDecoder().decode([Element].self, from: data)
        else { return nil }
        self = result
    }
    public var rawValue: String {
        guard let data = try? JSONEncoder().encode(self),
              let result = String(data: data, encoding: .utf8)
        else { return "[]" }
        return result
    }
}
extension Dictionary: @retroactive RawRepresentable where Key: Codable, Value: Codable {
    public init?(rawValue: String) {
        guard let data = rawValue.data(using: .utf8),
              let result = try? JSONDecoder().decode([Key: Value].self, from: data)
        else { return nil }

        self = result
    }

    public var rawValue: String {
        guard let data = try? JSONEncoder().encode(self),
              let result = String(data: data, encoding: .utf8)
        else { return "{}" }
        return result
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
