import SwiftUI
import Playgrounds
import AVFoundation
public import Combine

struct ContentView: View {
    init() {
        print(Date())
        /*
        print("-reseting all kits")
        songsNames.removeAll()
        songsURLs.removeAll()
        */
    }
    
    @State private var minAppWidth: CGFloat = 640
    @State private var minAppHeight: CGFloat = 500
    
    @State private var STATE: String = "main"
    
    @State private var player: AVAudioPlayer?
    @State private var pickSong: Bool = false
    @AppStorage("songURLs") private var songsURLs: [URL] = []
    @AppStorage("songNames") private var songsNames: [String] = []// "Kokot", "Kit2", "Name", "TuffAura", "Blablablablabla", "blublublu2", "hairyniggaremastered2"]
    @State private var songName: String = ""
    @State private var songURL: URL = URL(fileURLWithPath: "")
    @State private var disabledMessage: String = ""
    
    let timer = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()
    var body: some View {
        ZStack {
            switch STATE {
            case "main": mainMenu
            case "start": startMenu
                
            default: debugTest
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
    
    var debugTest: some View {
        ZStack {
            audioControls(url: songURL, start: -1.0, end: -1.0, playID: 0)
                .padding(.top, 150)
            audioControls(url: songURL, start: 60, end: 70, playID: 1)
                .padding(.top, 100)
        }
    }
    
    var mainMenu: some View {
        ZStack {
            if songsNames.isEmpty {
                Group {
                    Button(action: {
                        STATE = "start"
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
                            ForEach(0..<songsNames.count, id: \.self) { index in
                                ZStack {
                                    Button(action: {
                                        songName = songsNames[index]
                                        songURL = songsURLs[index]
                                        STATE = ""
                                    }) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 18)
                                                .foregroundStyle(Color.gray)
                                                .frame(width: 150, height: 150)
                                            Image(systemName: "photo")
                                                .font(.system(size: 80))
                                                .allowsHitTesting(false)
                                        }
                                    }.buttonStyle(.plain)
                                    Text(songsNames[index])
                                        .padding(.top, 180)
                                }.frame(width: 150, height: 180)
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
    
    var startMenu: some View {
        ZStack {
            Button(action: {
                
            }) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .foregroundStyle(Color.blue)
                        .frame(width: 150, height: 150)
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 80))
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
                    pickSong = true
                }.padding(.top, 100)
            } else {
                Button("Change song...") {
                    print(songURL)
                    pickSong = true
                }.padding(.top, 100)
            }
            
            if songURL != URL(fileURLWithPath: "") {
                Text(songURL.absoluteString)
                    .padding(.top, 50)
            }
            VStack {
                Spacer()
                Text(disabledMessage)
                if songName == "" || songURL == URL(fileURLWithPath: "") {
                    Button("Continue") {
                        disabledMessage = "You need to select the name and file."
                    }.buttonStyle(.glass)
                        .padding(.bottom, 20)
                } else {
                    Button("Continue") {
                        STATE = ""
                        songsNames.append(songName)
                        songsURLs.append(songURL)
                    }.buttonStyle(.glassProminent)
                        .padding(.bottom, 20)
                }
            }
            
        }.fileImporter(isPresented: $pickSong, allowedContentTypes: [.audio], allowsMultipleSelection: false) { result in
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
            
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Pick a song to start")
                    .font(.system(size: 25, weight: .bold, design: .default))
            }.sharedBackgroundVisibility(.hidden)
        }
    }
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
    func audioControls(url: URL, start: Float, end: Float, playID: Int) -> some View {
        ZStack {
            HStack {
                if isPlaying == false {
                    Button(action: {
                        player?.play()
                        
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
                            .overlay {Text("start == -1")}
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

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
