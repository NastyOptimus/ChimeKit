import SwiftUI

struct TeslaGuideView: View {
    var body: some View {
        List {
            Section("USB setup") {
                Text("Format the USB drive as exFAT / MS-DOS FAT / ext3 / ext4 (NTFS not supported).")
                Text("Create a folder at the root named: Boombox")
                Text("Put .wav or .mp3 files inside Boombox/.")
                Text("Tesla only shows the first five sounds alphabetically.")
                Text("Tesla manual says the Boombox drive can only contain one folder (can’t share with Dashcam).")
            }

            Section("In the car") {
                Text("Lock sound: Toybox → Boombox → Lock Sound")
                Text("Boombox requires Pedestrian Warning System (PWS).")
                Text("Some cars’ console USB ports are charge-only—use the glovebox USB for data if needed.")
            }
        }
        .navigationTitle("Tesla Guide")
    }
}
