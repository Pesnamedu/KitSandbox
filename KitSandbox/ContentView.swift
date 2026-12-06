import SwiftUI
import Playgrounds
import AVFoundation
public import Combine

struct ContentView: View {
    init() {
        print(Date())
        print("-reseting all kits")
        songsNames.removeAll()
        songsURLs.removeAll()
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
        }
    }
    
    var debugTest: some View {
        ZStack {
            
            audioControls()
                .padding(.top, 150)
        }
    }
    
    var mainMenu: some View {
        ZStack {
            if songsNames.isEmpty {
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
            } else {
                VStack {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 190, maximum: 250))]) {
                            ForEach(0..<songsNames.count, id: \.self) { index in
                                ZStack {
                                    Button(action: {
                                        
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
    func getDurationString() -> String{
        let s = Int(player?.duration ?? 0)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
    
    func audioControls() -> some View {
        ZStack {
            HStack {
                if isPlaying == false {
                    Button(action: {
                        player?.play()
                        isPlaying = player?.isPlaying
                    }) {
                        Image(systemName: "play.fill")
                    }
                } else if isPlaying == true {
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
                            player = try AVAudioPlayer(contentsOf: songURL)
                            player?.play()
                            isPlaying = player?.isPlaying
                            currentTime = Float(player?.currentTime ?? 0.67)
                            duration = Float(player?.duration ?? 0.67)
                        }
                        catch {
                            print("something went wrong")
                        }
                    }) {
                        Image(systemName: "play.fill")
                    }
                }
                
                TimelineView(.periodic(from: .now, by: 0.1)) { context in
                    Text(getCurrentTimeString())
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                }
                
                Slider(
                    value: $currentTime,
                    in: 0...duration,
                    onEditingChanged: { editing in
                        isEditing = editing
                        player?.currentTime = TimeInterval(currentTime)
                    }
                ).frame(width: 200)
                
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(getDurationString())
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
