// The types iOS declares, as Apple's documentation lists them ("System-declared uniform type identifiers"):
// the identifier, what it conforms to, its file name extensions and its MIME type.

extension UTType {
    typealias Declaration = (identifier: String, parents: [String], extensions: [String], mime: String?)

    static let declarations: [Declaration] = [
        ("public.item", [], [], nil),
        ("public.content", [], [], nil),
        ("public.composite-content", ["public.content"], [], nil),
        ("public.disk-image", ["public.archive"], [], nil),
        ("public.data", ["public.item"], [], nil),
        ("public.directory", ["public.item"], [], nil),
        ("com.apple.resolvable", [], [], nil),
        ("public.symlink", ["com.apple.resolvable", "public.item"], [], nil),
        ("public.executable", ["public.data"], [], nil),
        ("com.apple.mount-point", ["com.apple.resolvable"], [], nil),
        ("com.apple.alias-file", ["com.apple.resolvable"], [], nil),
        ("com.apple.bookmark", ["public.data", "com.apple.resolvable"], [], nil),
        ("public.url", ["public.data"], [], nil),
        ("public.file-url", ["public.url"], [], nil),
        ("public.text", ["public.data", "public.content"], [], nil),
        ("public.plain-text", ["public.text"], ["txt", "text"], "text/plain"),
        ("public.utf8-plain-text", ["public.plain-text"], [], "text/plain;charset=utf-8"),
        ("public.utf16-external-plain-text", ["public.plain-text"], [], "text/plain;charset=utf-16"),
        ("public.utf16-plain-text", ["public.plain-text"], [], nil),
        ("public.delimited-values-text", ["public.text"], [], nil),
        ("public.comma-separated-values-text", ["public.delimited-values-text"], ["csv"], "text/csv"),
        ("public.tab-separated-values-text", ["public.delimited-values-text"], ["tsv"], "text/tab-separated-values"),
        ("public.utf8-tab-separated-values-text", ["public.tab-separated-values-text", "public.utf8-plain-text"], [], nil),
        ("public.rtf", ["public.text"], ["rtf"], "text/rtf"),
        ("public.html", ["public.text"], ["html", "htm", "shtml", "shtm"], "text/html"),
        ("public.xml", ["public.text"], ["xml"], "application/xml"),
        ("public.yaml", ["public.text"], ["yml", "yaml"], "application/x-yaml"),
        ("public.css", ["public.text"], ["css"], "text/css"),
        ("public.source-code", ["public.plain-text"], [], nil),
        ("public.assembly-source", ["public.source-code"], ["s"], nil),
        ("public.c-source", ["public.source-code"], ["c"], nil),
        ("public.objective-c-source", ["public.source-code"], ["m"], nil),
        ("public.swift-source", ["public.source-code"], ["swift"], nil),
        ("public.c-plus-plus-source", ["public.source-code"], ["cp", "cpp", "c++", "cc", "cxx"], nil),
        ("public.objective-c-plus-plus-source", ["public.source-code"], ["mm"], nil),
        ("public.c-header", ["public.source-code"], ["h"], nil),
        ("public.c-plus-plus-header", ["public.source-code"], ["hpp", "h++", "hxx", "hh"], nil),
        ("public.script", ["public.source-code"], [], nil),
        ("com.apple.applescript.text", ["public.script"], ["applescript"], nil),
        ("com.apple.applescript.script", ["public.data", "public.script"], ["scpt"], nil),
        ("com.apple.applescript.script-bundle", ["com.apple.bundle", "com.apple.package", "public.script"], ["scptd"], nil),
        ("com.netscape.javascript-source", ["public.source-code", "public.executable"], ["js", "jscript", "javascript"], "text/javascript"),
        ("public.shell-script", ["public.script"], ["sh", "command"], nil),
        ("public.perl-script", ["public.shell-script"], ["pl", "pm"], nil),
        ("public.python-script", ["public.shell-script"], ["py"], nil),
        ("public.ruby-script", ["public.shell-script"], ["rb", "rbw"], nil),
        ("public.php-script", ["public.shell-script"], ["php", "php3", "php4", "ph3", "ph4", "phtml"], "text/php"),
        ("public.make-source", ["public.script"], ["mk", "mak"], nil),
        ("public.json", ["public.text"], ["json"], "application/json"),
        ("com.apple.property-list", ["public.data"], ["plist"], nil),
        ("com.apple.xml-property-list", ["com.apple.property-list", "public.xml"], [], nil),
        ("com.apple.binary-property-list", ["com.apple.property-list"], [], nil),
        ("com.adobe.pdf", ["public.data", "public.composite-content"], ["pdf"], "application/pdf"),
        ("com.apple.rtfd", ["public.composite-content", "com.apple.package"], ["rtfd"], nil),
        ("com.apple.flat-rtfd", ["public.composite-content", "public.data"], [], nil),
        ("com.apple.webarchive", ["public.data", "public.composite-content"], ["webarchive"], "application/x-webarchive"),
        ("public.image", ["public.data", "public.content"], [], nil),
        ("public.jpeg", ["public.image"], ["jpeg", "jpg", "jpe"], "image/jpeg"),
        ("public.tiff", ["public.image"], ["tiff", "tif"], "image/tiff"),
        ("com.compuserve.gif", ["public.image"], ["gif"], "image/gif"),
        ("public.png", ["public.image"], ["png"], "image/png"),
        ("com.apple.icns", ["public.image"], ["icns"], nil),
        ("com.microsoft.bmp", ["public.image"], ["bmp", "dib"], "image/bmp"),
        ("com.microsoft.ico", ["public.image"], ["ico"], "image/vnd.microsoft.icon"),
        ("public.camera-raw-image", ["public.image"], [], nil),
        ("public.svg-image", ["public.image", "public.xml"], ["svg", "svgz"], "image/svg+xml"),
        ("com.apple.live-photo", [], [], nil),
        ("public.heif-standard", ["public.image"], ["heif", "hif"], "image/heif"),
        ("public.heic", ["public.heif-standard"], ["heic"], "image/heic"),
        ("public.heics", ["public.heif-standard"], ["heics"], "image/heic-sequence"),
        ("org.webmproject.webp", ["public.image"], ["webp"], "image/webp"),
        ("com.ilm.openexr-image", ["public.image"], ["exr"], nil),
        ("com.adobe.raw-image", ["public.camera-raw-image"], ["dng"], "image/x-adobe-dng"),
        ("public.jpeg-xl", ["public.image"], ["jxl"], "image/jxl"),
        ("public.3d-content", ["public.content"], [], nil),
        ("com.pixar.universal-scene-description", ["public.3d-content", "public.data"], ["usd", "usda", "usdc"], nil),
        ("com.pixar.universal-scene-description-mobile", ["com.pixar.universal-scene-description"], ["usdz"], "model/vnd.usdz+zip"),
        ("com.apple.reality", ["public.data"], ["reality"], nil),
        ("com.apple.scenekit.scene", ["public.3d-content", "public.data"], ["scn"], nil),
        ("com.apple.arobject", ["public.data"], ["arobject"], nil),
        ("public.audiovisual-content", ["public.data", "public.content"], [], nil),
        ("public.movie", ["public.audiovisual-content"], [], nil),
        ("public.video", ["public.movie"], [], nil),
        ("public.audio", ["public.audiovisual-content"], [], nil),
        ("com.apple.quicktime-movie", ["public.movie"], ["mov", "qt"], "video/quicktime"),
        ("public.mpeg", ["public.movie"], ["mpg", "mpeg", "mpe", "m75", "m15"], "video/mpeg"),
        ("public.mpeg-2-video", ["public.video"], ["m2v"], "video/mpeg2"),
        ("public.mpeg-2-transport-stream", ["public.movie"], ["ts"], nil),
        ("public.mp3", ["public.audio"], ["mp3", "mpga"], "audio/mpeg"),
        ("public.mpeg-4", ["public.movie"], ["mp4", "mpg4"], "video/mp4"),
        ("public.mpeg-4-audio", ["public.audio"], ["mp4"], "audio/mp4"),
        ("com.apple.protected-mpeg-4-audio", ["public.audio"], ["m4p"], nil),
        ("com.apple.protected-mpeg-4-video", ["public.movie"], ["m4v"], nil),
        ("public.avi", ["public.movie"], ["avi", "vfw"], "video/avi"),
        ("public.aiff-audio", ["public.audio"], ["aiff", "aif"], "audio/aiff"),
        ("com.microsoft.waveform-audio", ["public.audio"], ["wav", "wave", "bwf"], "audio/vnd.wave"),
        ("public.midi-audio", ["public.audio"], ["midi", "mid", "smf", "kar"], "audio/midi"),
        ("public.playlist", [], [], nil),
        ("public.m3u-playlist", ["public.text", "public.playlist"], ["m3u", "m3u8"], "audio/mpegurl"),
        ("public.folder", ["public.directory"], [], nil),
        ("public.volume", ["public.folder"], [], nil),
        ("com.apple.package", ["public.directory"], [], nil),
        ("com.apple.bundle", ["public.directory"], ["bundle"], nil),
        ("com.apple.plugin", ["com.apple.bundle", "com.apple.package"], ["plugin"], nil),
        ("com.apple.metadata-importer", ["com.apple.plugin"], ["mdimporter"], nil),
        ("com.apple.quicklook-generator", ["com.apple.plugin"], ["qlgenerator"], nil),
        ("com.apple.xpc-service", ["com.apple.bundle", "com.apple.package"], ["xpc"], nil),
        ("com.apple.framework", ["com.apple.bundle"], ["framework"], nil),
        ("com.apple.application", ["public.executable"], [], nil),
        ("com.apple.application-bundle", ["com.apple.application", "com.apple.bundle", "com.apple.package"], ["app"], nil),
        ("com.apple.application-and-system-extension", ["com.apple.xpc-service"], ["appex"], nil),
        ("public.unix-executable", ["public.executable"], [], nil),
        ("com.microsoft.windows-executable", ["public.executable"], ["exe"], "application/x-msdownload"),
        ("com.apple.systempreference.prefpane", ["com.apple.package", "com.apple.bundle"], ["prefpane"], nil),
        ("public.archive", ["public.data"], [], nil),
        ("org.gnu.gnu-zip-archive", ["public.data", "public.archive"], ["gz", "gzip"], "application/x-gzip"),
        ("public.bzip2-archive", ["public.data", "public.archive"], ["bz2", "bzip2"], "application/x-bzip2"),
        ("public.zip-archive", ["public.archive"], ["zip"], "application/zip"),
        ("com.apple.archive", ["public.archive"], ["aar", "yaa"], nil),
        ("public.tar-archive", ["public.archive"], ["tar"], "application/x-tar"),
        ("public.spreadsheet", ["public.content"], [], nil),
        ("public.presentation", ["public.composite-content"], [], nil),
        ("public.database", [], [], nil),
        ("public.message", [], [], nil),
        ("public.contact", [], [], nil),
        ("public.vcard", ["public.text", "public.contact"], ["vcf", "vcard"], "text/vcard"),
        ("public.to-do-item", [], [], nil),
        ("public.calendar-event", [], [], nil),
        ("public.email-message", ["public.message"], [], nil),
        ("com.apple.internet-location", ["public.data"], [], nil),
        ("com.microsoft.internet-shortcut", ["public.data"], ["url"], nil),
        ("public.font", [], [], nil),
        ("public.bookmark", [], [], nil),
        ("com.rsa.pkcs-12", ["public.data"], ["p12", "pfx"], "application/x-pkcs12"),
        ("public.x509-certificate", ["public.data"], ["cer", "crt", "der"], "application/x-x509-ca-cert"),
        ("org.idpf.epub-container", ["public.data", "public.composite-content"], ["epub"], "application/epub+zip"),
        ("public.log", ["public.text"], ["log"], nil),
        ("com.apple.haptics.ahap", ["public.data"], ["ahap"], nil),
        ("public.geojson", ["public.json"], ["geojson"], "application/geo+json"),
        ("com.apple.linkpresentation.metadata", ["public.data"], [], nil),
    ]
    static let declared = Dictionary(uniqueKeysWithValues: declarations.map { ($0.identifier, $0) })
}

extension UTType {
    public static var item: UTType { UTType(known: "public.item") }
    public static var content: UTType { UTType(known: "public.content") }
    public static var compositeContent: UTType { UTType(known: "public.composite-content") }
    public static var diskImage: UTType { UTType(known: "public.disk-image") }
    public static var data: UTType { UTType(known: "public.data") }
    public static var directory: UTType { UTType(known: "public.directory") }
    public static var resolvable: UTType { UTType(known: "com.apple.resolvable") }
    public static var symbolicLink: UTType { UTType(known: "public.symlink") }
    public static var executable: UTType { UTType(known: "public.executable") }
    public static var mountPoint: UTType { UTType(known: "com.apple.mount-point") }
    public static var aliasFile: UTType { UTType(known: "com.apple.alias-file") }
    public static var urlBookmarkData: UTType { UTType(known: "com.apple.bookmark") }
    public static var url: UTType { UTType(known: "public.url") }
    public static var fileURL: UTType { UTType(known: "public.file-url") }
    public static var text: UTType { UTType(known: "public.text") }
    public static var plainText: UTType { UTType(known: "public.plain-text") }
    public static var utf8PlainText: UTType { UTType(known: "public.utf8-plain-text") }
    public static var utf16ExternalPlainText: UTType { UTType(known: "public.utf16-external-plain-text") }
    public static var utf16PlainText: UTType { UTType(known: "public.utf16-plain-text") }
    public static var delimitedText: UTType { UTType(known: "public.delimited-values-text") }
    public static var commaSeparatedText: UTType { UTType(known: "public.comma-separated-values-text") }
    public static var tabSeparatedText: UTType { UTType(known: "public.tab-separated-values-text") }
    public static var utf8TabSeparatedText: UTType { UTType(known: "public.utf8-tab-separated-values-text") }
    public static var rtf: UTType { UTType(known: "public.rtf") }
    public static var html: UTType { UTType(known: "public.html") }
    public static var xml: UTType { UTType(known: "public.xml") }
    public static var yaml: UTType { UTType(known: "public.yaml") }
    public static var css: UTType { UTType(known: "public.css") }
    public static var sourceCode: UTType { UTType(known: "public.source-code") }
    public static var assemblyLanguageSource: UTType { UTType(known: "public.assembly-source") }
    public static var cSource: UTType { UTType(known: "public.c-source") }
    public static var objectiveCSource: UTType { UTType(known: "public.objective-c-source") }
    public static var swiftSource: UTType { UTType(known: "public.swift-source") }
    public static var cPlusPlusSource: UTType { UTType(known: "public.c-plus-plus-source") }
    public static var objectiveCPlusPlusSource: UTType { UTType(known: "public.objective-c-plus-plus-source") }
    public static var cHeader: UTType { UTType(known: "public.c-header") }
    public static var cPlusPlusHeader: UTType { UTType(known: "public.c-plus-plus-header") }
    public static var script: UTType { UTType(known: "public.script") }
    public static var appleScript: UTType { UTType(known: "com.apple.applescript.text") }
    public static var osaScript: UTType { UTType(known: "com.apple.applescript.script") }
    public static var osaScriptBundle: UTType { UTType(known: "com.apple.applescript.script-bundle") }
    public static var javaScript: UTType { UTType(known: "com.netscape.javascript-source") }
    public static var shellScript: UTType { UTType(known: "public.shell-script") }
    public static var perlScript: UTType { UTType(known: "public.perl-script") }
    public static var pythonScript: UTType { UTType(known: "public.python-script") }
    public static var rubyScript: UTType { UTType(known: "public.ruby-script") }
    public static var phpScript: UTType { UTType(known: "public.php-script") }
    public static var makefile: UTType { UTType(known: "public.make-source") }
    public static var json: UTType { UTType(known: "public.json") }
    public static var propertyList: UTType { UTType(known: "com.apple.property-list") }
    public static var xmlPropertyList: UTType { UTType(known: "com.apple.xml-property-list") }
    public static var binaryPropertyList: UTType { UTType(known: "com.apple.binary-property-list") }
    public static var pdf: UTType { UTType(known: "com.adobe.pdf") }
    public static var rtfd: UTType { UTType(known: "com.apple.rtfd") }
    public static var flatRTFD: UTType { UTType(known: "com.apple.flat-rtfd") }
    public static var webArchive: UTType { UTType(known: "com.apple.webarchive") }
    public static var image: UTType { UTType(known: "public.image") }
    public static var jpeg: UTType { UTType(known: "public.jpeg") }
    public static var tiff: UTType { UTType(known: "public.tiff") }
    public static var gif: UTType { UTType(known: "com.compuserve.gif") }
    public static var png: UTType { UTType(known: "public.png") }
    public static var icns: UTType { UTType(known: "com.apple.icns") }
    public static var bmp: UTType { UTType(known: "com.microsoft.bmp") }
    public static var ico: UTType { UTType(known: "com.microsoft.ico") }
    public static var rawImage: UTType { UTType(known: "public.camera-raw-image") }
    public static var svg: UTType { UTType(known: "public.svg-image") }
    public static var livePhoto: UTType { UTType(known: "com.apple.live-photo") }
    public static var heif: UTType { UTType(known: "public.heif-standard") }
    public static var heic: UTType { UTType(known: "public.heic") }
    public static var heics: UTType { UTType(known: "public.heics") }
    public static var webP: UTType { UTType(known: "org.webmproject.webp") }
    public static var exr: UTType { UTType(known: "com.ilm.openexr-image") }
    public static var dng: UTType { UTType(known: "com.adobe.raw-image") }
    public static var jpegxl: UTType { UTType(known: "public.jpeg-xl") }
    public static var threeDContent: UTType { UTType(known: "public.3d-content") }
    public static var usd: UTType { UTType(known: "com.pixar.universal-scene-description") }
    public static var usdz: UTType { UTType(known: "com.pixar.universal-scene-description-mobile") }
    public static var realityFile: UTType { UTType(known: "com.apple.reality") }
    public static var sceneKitScene: UTType { UTType(known: "com.apple.scenekit.scene") }
    public static var arReferenceObject: UTType { UTType(known: "com.apple.arobject") }
    public static var audiovisualContent: UTType { UTType(known: "public.audiovisual-content") }
    public static var movie: UTType { UTType(known: "public.movie") }
    public static var video: UTType { UTType(known: "public.video") }
    public static var audio: UTType { UTType(known: "public.audio") }
    public static var quickTimeMovie: UTType { UTType(known: "com.apple.quicktime-movie") }
    public static var mpeg: UTType { UTType(known: "public.mpeg") }
    public static var mpeg2Video: UTType { UTType(known: "public.mpeg-2-video") }
    public static var mpeg2TransportStream: UTType { UTType(known: "public.mpeg-2-transport-stream") }
    public static var mp3: UTType { UTType(known: "public.mp3") }
    public static var mpeg4Movie: UTType { UTType(known: "public.mpeg-4") }
    public static var mpeg4Audio: UTType { UTType(known: "public.mpeg-4-audio") }
    public static var appleProtectedMPEG4Audio: UTType { UTType(known: "com.apple.protected-mpeg-4-audio") }
    public static var appleProtectedMPEG4Video: UTType { UTType(known: "com.apple.protected-mpeg-4-video") }
    public static var avi: UTType { UTType(known: "public.avi") }
    public static var aiff: UTType { UTType(known: "public.aiff-audio") }
    public static var wav: UTType { UTType(known: "com.microsoft.waveform-audio") }
    public static var midi: UTType { UTType(known: "public.midi-audio") }
    public static var playlist: UTType { UTType(known: "public.playlist") }
    public static var m3uPlaylist: UTType { UTType(known: "public.m3u-playlist") }
    public static var folder: UTType { UTType(known: "public.folder") }
    public static var volume: UTType { UTType(known: "public.volume") }
    public static var package: UTType { UTType(known: "com.apple.package") }
    public static var bundle: UTType { UTType(known: "com.apple.bundle") }
    public static var pluginBundle: UTType { UTType(known: "com.apple.plugin") }
    public static var spotlightImporter: UTType { UTType(known: "com.apple.metadata-importer") }
    public static var quickLookGenerator: UTType { UTType(known: "com.apple.quicklook-generator") }
    public static var xpcService: UTType { UTType(known: "com.apple.xpc-service") }
    public static var framework: UTType { UTType(known: "com.apple.framework") }
    public static var application: UTType { UTType(known: "com.apple.application") }
    public static var applicationBundle: UTType { UTType(known: "com.apple.application-bundle") }
    public static var applicationExtension: UTType { UTType(known: "com.apple.application-and-system-extension") }
    public static var unixExecutable: UTType { UTType(known: "public.unix-executable") }
    public static var exe: UTType { UTType(known: "com.microsoft.windows-executable") }
    public static var systemPreferencesPane: UTType { UTType(known: "com.apple.systempreference.prefpane") }
    public static var archive: UTType { UTType(known: "public.archive") }
    public static var gzip: UTType { UTType(known: "org.gnu.gnu-zip-archive") }
    public static var bz2: UTType { UTType(known: "public.bzip2-archive") }
    public static var zip: UTType { UTType(known: "public.zip-archive") }
    public static var appleArchive: UTType { UTType(known: "com.apple.archive") }
    public static var tarArchive: UTType { UTType(known: "public.tar-archive") }
    public static var spreadsheet: UTType { UTType(known: "public.spreadsheet") }
    public static var presentation: UTType { UTType(known: "public.presentation") }
    public static var database: UTType { UTType(known: "public.database") }
    public static var message: UTType { UTType(known: "public.message") }
    public static var contact: UTType { UTType(known: "public.contact") }
    public static var vCard: UTType { UTType(known: "public.vcard") }
    public static var toDoItem: UTType { UTType(known: "public.to-do-item") }
    public static var calendarEvent: UTType { UTType(known: "public.calendar-event") }
    public static var emailMessage: UTType { UTType(known: "public.email-message") }
    public static var internetLocation: UTType { UTType(known: "com.apple.internet-location") }
    public static var internetShortcut: UTType { UTType(known: "com.microsoft.internet-shortcut") }
    public static var font: UTType { UTType(known: "public.font") }
    public static var bookmark: UTType { UTType(known: "public.bookmark") }
    public static var pkcs12: UTType { UTType(known: "com.rsa.pkcs-12") }
    public static var x509Certificate: UTType { UTType(known: "public.x509-certificate") }
    public static var epub: UTType { UTType(known: "org.idpf.epub-container") }
    public static var log: UTType { UTType(known: "public.log") }
    public static var ahap: UTType { UTType(known: "com.apple.haptics.ahap") }
    public static var geoJSON: UTType { UTType(known: "public.geojson") }
    public static var linkPresentationMetadata: UTType { UTType(known: "com.apple.linkpresentation.metadata") }
}
