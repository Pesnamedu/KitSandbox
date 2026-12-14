import SwiftUI
import Playgrounds
import AVFoundation
import UniformTypeIdentifiers
public import Combine

struct trimKey: Hashable, Codable {
    let id: Int
    let kitPart: String
}

struct trimms: Codable {
    let startTrim: Float
    let endTrim: Float
}

struct ContentView: View {
    init() {
        print(Date())
        /*
        print("-reseting all kits")
        songsNames.removeAll()
        songsURLs.removeAll()
        imagesURLs.removeAll()
        songsDurations.removeAll()
        */
    }
    
    @State private var minAppWidth: CGFloat = 640
    @State private var minAppHeight: CGFloat = 500
    
    @State private var STATE: String = "main"
    
    @State private var player: AVAudioPlayer?
    @State private var doFileImporter: Bool = false
    @State private var importType: UTType = .plainText
    @AppStorage("songURLs") private var songsURLs: [URL] = []
    @AppStorage("songNames") private var songsNames: [String] = []
    @AppStorage("imageURLs") private var imagesURLs: [URL] = []
    @State private var songName: String = ""
    @State private var songURL: URL = URL(fileURLWithPath: "")
    @State private var imageURL: URL = URL(fileURLWithPath: "")
    @State private var disabledMessage: String = ""
    //MARK: Body
    let timer = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()
    var body: some View {
        ZStack {
            switch STATE {
            case "main": mainMenuView
            case "start": startMenuView
            case "trim": trimSongView
                
            default: debugTestView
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
    //MARK: Debug test
    var debugTestView: some View {
        ZStack {
            VStack {
                ForEach(0...13, id: \.self) { index in
                    VStack {
                        Text(kitPartsNames[index]).padding(.leading, 50)
                        //Spacer()
                        audioControls(url: songURL, start: kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[index])]?.startTrim ?? -1, end: kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[index])]?.endTrim ?? -1, playID: index, isTrimming: false)
                            //.padding(.trailing, 160)
                            .frame(height: 30)
                        
                    }
                }
            }
        }.toolbar() {
            ToolbarItem(placement: .principal) {
                HStack {
                    if imagesURLs[kitID] != URL(fileURLWithPath: "") {
                        if let nsImage = loadImage(from: imagesURLs[kitID]) {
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
                    Text(songsNames[kitID])
                        .font(.system(size: 25, weight: .bold, design: .default))
                }
            }.sharedBackgroundVisibility(.hidden)
        }
    }
    //MARK: Main menu
    @State private var kitID: Int = 0
    var mainMenuView: some View {
        ZStack {
            if songsNames.isEmpty {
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
                        .padding(.top, 180)
                }.padding(.bottom, 180)
            } else {
                VStack {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 190, maximum: 250))]) {
                            ForEach(0..<songsNames.count + 1, id: \.self) { index in
                                if index < songsNames.count {
                                    ZStack {
                                        Button(action: {
                                            songName = songsNames[index]
                                            songURL = songsURLs[index]
                                            kitID = index
                                            STATE = ""
                                        }) {
                                            ZStack {
                                                if imagesURLs.count > index {
                                                    if imagesURLs[index] == URL(fileURLWithPath: "") {
                                                        RoundedRectangle(cornerRadius: 18)
                                                            .foregroundStyle(Color.gray)
                                                            .frame(width: 150, height: 150)
                                                        Image(systemName: "photo")
                                                            .font(.system(size: 80))
                                                            .allowsHitTesting(false)
                                                    } else {
                                                        if let nsImage = loadImage(from: imagesURLs[index]) {
                                                            Image(nsImage: nsImage)
                                                                .resizable()
                                                                .scaledToFit()
                                                                .frame(width: 150, height: 150)
                                                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                                        }
                                                    }
                                                }
                                            }
                                        }.buttonStyle(.plain)
                                        Text(songsNames[index])
                                            .padding(.top, 180)
                                    }.frame(width: 150, height: 180)
                                } else {
                                    ZStack {
                                        Button(action: {
                                            STATE = "start"
                                            kitID = songsNames.count
                                        }) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 18)
                                                    .foregroundStyle(Color.blue)
                                                    .frame(width: 150, height: 150)
                                                Image(systemName: "plus.app")
                                                    .font(.system(size: 100))
                                            }
                                        }.buttonStyle(.plain)
                                        Text("Create a new kit")
                                            .padding(.top, 180)
                                    }
                                }
                            }
                        }.padding(.top, 10)
                    }.padding(.horizontal, 20)
                    Spacer()
                }
            }
        }.toolbar {
            ToolbarItem(placement: .principal) {
                Text("Main menu")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
        }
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
                if songName == "" || songURL == URL(fileURLWithPath: "") && imageURL != URL(fileURLWithPath: "") {
                    Button("Continue") {
                        disabledMessage = "You need to select the name and file."
                    }.buttonStyle(.glass)
                        .padding(.bottom, 20)
                } else {
                    Button("Continue") {
                        
                        songsNames.append(songName)
                        songsURLs.append(songURL)
                        imagesURLs.append(imageURL)
                        print("Song URL: \(songURL)")
                        Task {
                            do {
                                player = try AVAudioPlayer(contentsOf: songURL)
                                songsDurations.append(Float(player?.duration ?? 0.67))
                                print(player?.duration ?? "Err loading duration")
                            } catch {
                                print("Failed to load duration: \\(error)")
                            }
                            print("Songs Durations \(songsDurations)")
                            partNumber = 0
                            STATE = "trim"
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
    
    //MARK: Trimming
    @AppStorage("kitsTrimms") private var kitsTrimms: [trimKey: trimms] = [:]
    
    @State private var partNumber: Int = 0
    let kitPartsNames: [String] = ["Main Menu", "Match Start", "Choose Team", "RoundStart", "Round Won", "Round Lost", "Match End", "Action", "Bomb Planted", "Bomb 10 Seconds Countdown", "Round 10 Seconds Countdown", "Death Camera", "MVP Anthem Var 1", "MVP Anthem Var 2"]
    let kitPartsHints: [String] = ["This will play in the lobby when not playing any match.", "This will play when the match begins, while the game loads.", "This will play while player chooses teams on the start of a match.", "This will play on the start of every round.", "This will play when your team wins a round and the MVP doesn's have a Music kit.", "This will play when your team loses a round and the MVP doesn's have a Music kit.", "This will play when the match ends.", "This will play when freeze time ends and action begins.", "This will play after the bomb has been planted.", "This will start playing 10 seconds before the bomb explodes.", "This will start playing 10 seconds before the round ends.", "This will play after the player dies and views the death camera.", "This will play when the player is MVP.", "This will play when the player is MVP."]
    
    @State private var songsDurations: [Float] = []
    
    @State private var trimming: String = "Main Menu"
    @State private var startTrim: String = "0.0"
    @State private var endTrim: String = "0.0"
    
    @State private var previewStart: Float = 0.0
    @State private var previewEnd: Float = 0.0
    var trimSongView: some View {
        ZStack {
            VStack {
                Text(kitPartsNames[partNumber])
                    .font(.title)
                    .padding(.top, 160)
                Text(kitPartsHints[partNumber])
                Spacer()
            }
            VStack {
                Spacer()
                Text("Duration: \(songsDurations[songsDurations.count - 1])")
            }
            
            HStack {
                TextField("Start", text: $startTrim)
                    .frame(width: 45)
                    .onChange(of: startTrim) { _, newValue in
                        startTrim = newValue.filter { $0.isNumber || $0 == "."}
                    }
                TextField("End", text: $endTrim)
                    .frame(width: 45)
                    .padding(.leading, 210)
                    .onChange(of: endTrim) { _, newValue in
                        endTrim = newValue.filter { $0.isNumber || $0 == "."}
                    }
            }.padding(.bottom, 80)
                .padding(.leading, 52)
            
            if Float(startTrim) ?? 0.0 < Float(endTrim) ?? 0.0 && Float(endTrim) ?? 0.0 < songsDurations[songsDurations.count - 1]{
                Button(action: {
                    if Float(startTrim) ?? 0.0 == 0.0 {
                        previewStart = -1
                    } else {
                        previewStart = Float(startTrim)!
                    }
                    if Float(endTrim) ?? 0.0 == 0.0 {
                        previewEnd = -1
                    } else {
                        previewEnd = Float(endTrim)!
                    }
                    
                }) {
                    Text("Save trim")
                }.buttonStyle(.glassProminent)
                    .padding(.top, 10)
            } else {
                Button(action: {
                    print("didnt save")
                }) {
                    Text("Save trim")
                }.buttonStyle(.glass)
                    .padding(.top, 10)
            }
            
            audioControls(url: songURL, start: previewStart, end: previewEnd, playID: 100, isTrimming: true)
                .padding(.bottom, 80)
            
            Button(action: {
                if partNumber == 13 {
                    STATE = ""
                }
                player?.stop()
                //let newTrim: [trimKey: trimms] = [trimKey(id: kitID, kitPart: kitPartsNames[partNumber]): trimms(startTrim: previewStart, endTrim: previewEnd)]
                kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[partNumber])] = trimms(startTrim: previewStart, endTrim: previewEnd)
                print("Start trim")
                print(kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[partNumber])]?.startTrim ?? "Error")
                print("End trim")
                print(kitsTrimms[trimKey(id: kitID, kitPart: kitPartsNames[partNumber])]?.endTrim ?? "Error")
                partNumber += 1
                previewStart = 0.0
                previewEnd = 0.0
                startTrim = "0.0"
                endTrim = "0.0"
                print("Entire list")
                print(kitsTrimms)
            }) {
                Text("Save & Continue")
            }.buttonStyle(.glassProminent)
                .padding(.top, 100)
        
        }.toolbar {
            ToolbarItem(placement: .principal) {
                Text("Trim song")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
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
                            if start != -1 {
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
