// An iOS app's (or a package's) Swift source as Linux compiles it, and what it then imports: shared by
// survey.mjs and launch.mjs, so that what is surveyed is what is built.
import { stripped } from '../objc-free.mjs';
import { asOf, masked, ORACLE, SWIFTS_OWN } from '../availability.mjs';

const coreFoundation = [...['CFTypeRef', 'CFString', 'CFMutableString', 'CFDictionary', 'CFMutableDictionary', 'CFArray', 'CFMutableArray', 'CFData', 'CFMutableData', 'CFURL', 'CFNumber', 'CFBoolean', 'CFError', 'CFErrorDomain', 'CFDate', 'CFPropertyList', 'CFUUID', 'CFAttributedString', 'CFLocale', 'CFNotificationCallback'].map((n) => ['typealias', n]), ['typealias', 'fpos_t'], ['typealias', 'CFReadStream'], ['typealias', 'CFWriteStream'], ['struct', 'CFStreamPropertyKey'], ['typealias', 'CFStringEncoding'], ['enum', 'CFStringEncodings'], ['typealias', 'CFRange'], ...['kCFStringTransformToUnicodeName', 'kCFStringTransformToLatin', 'kCFStringTransformStripDiacritics', 'kCFStringTransformStripCombiningMarks', 'kCFStringTransformMandarinLatin', 'kCFStringTransformToXMLHex', 'kCFPreferencesAnyApplication', 'kCFPreferencesCurrentApplication', 'kCFPreferencesCurrentUser', 'kCFPreferencesAnyUser', 'kCFPreferencesCurrentHost', 'kCFPreferencesAnyHost'].map((n) => ['let', n]), ['func', 'CFRangeMake'], ['func', 'CFStringGetLength'], ['func', 'CFStringTransform'], ['class', 'MeasurementFormatter'], ['class', 'NumberFormatter'], ['class', 'PersonNameComponentsFormatter'], ['class', 'CFNotificationCenter'], ['struct', 'CFNotificationName'], ['enum', 'CFNotificationSuspensionBehavior'], ...['kCFBundleVersionKey', 'kCFBundleNameKey', 'kCFBundleIdentifierKey', 'kCFBundleExecutableKey', 'kCFBooleanTrue', 'kCFBooleanFalse', 'NSURLAuthenticationMethodServerTrust', 'kCFPreferencesCurrentApplication', 'kCFPreferencesAnyHost', 'kCFPreferencesCurrentHost', 'kCFPreferencesAnyUser', 'kCFPreferencesCurrentUser'].map((n) => ['let', n]), ...['CFDataCreateMutable', 'CFURLCreateWithString', 'sysctlbyname', 'CFErrorCreate', 'CFStreamCreatePairWithSocketToHost', 'CFReadStreamSetProperty', 'CFWriteStreamSetProperty', 'CFReadStreamCopyProperty', 'CFWriteStreamCopyProperty', 'CFReadStreamSetDispatchQueue', 'CFWriteStreamSetDispatchQueue', 'CFPreferencesCopyAppValue', 'CFPreferencesSetAppValue', 'CFPreferencesAppSynchronize', 'CFDictionaryGetValue', 'CFDictionaryGetValueIfPresent'].map((n) => ['func', n]), ['class', 'DateComponentsFormatter']];

/** The source rewritten: no Objective-C names, submodules as their framework, `os(iOS)` read as true. */
export function linuxSource(text, { beside = false } = {}) {
  // What it keeps for an iOS after the oracle's is not what the oracle runs.
  text = asOf(text) ?? text;
  // CryptoKit under the name it has as a package: here the two are one module, imported by the first.
  text = text.replace(/^([ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*(?:(?:public|package|internal|private|fileprivate)[ \t]+)?import[ \t]+(?:\w+[ \t]+(?=Crypto\.))?)Crypto(?=[ \t]*(?:$|;|\/\/|\.))/gm, '$1CryptoKit').replace(/(?<![\w."])Crypto\.(?=[A-Z])/g, 'CryptoKit.');
  // (Its extras by the older name too, and the Secure Enclave, a module of its own.)
  text = text.replace(/^([ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*(?:(?:public|package|internal|private|fileprivate)[ \t]+)?import[ \t]+)_CryptoExtras\b/gm, '$1CryptoExtras');
  if (/\bSecureEnclave\b/.test(text)) text = text.replace(/(?<![\w.])CryptoKit\.SecureEnclave\b/g, 'SecureEnclave').replace(/^([ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*)((?:public|package|internal|private|fileprivate)[ \t]+)?(import[ \t]+)(CryptoKit)\b/gm, (_, marks, level = '', word) => `${marks}${level}${word}CryptoKit; ${level}${word}MotuSecureEnclave`);
  // A framework's part for SwiftUI, by the module of its own it is in (`_MapKit_SwiftUI`): here it is in the framework's.
  text = text.replace(/^([ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*import[ \t]+)_(\w+)_SwiftUI\b(?=[ \t]*(?:$|;|\/\/))/gm, '$1$2');
  // GameKit brings GameplayKit with it, a module of its own here.
  if (/\bGK(?:Random|MersenneTwister|ARC4|LinearCongruential|Gaussian|Shuffled)\w*/.test(text)) text = text.replace(/^([ \t]*import[ \t]+)GameKit\b(?=[ \t]*$)/m, '$1GameKit; import GameplayKit');
  // Foundation has an `Expression` too since iOS 18: the one of a file over SQLite.swift that says what it holds is SQLite's.
  if (/^\s*(?:@\w+\s+)*import\s+SQLite\s*$/m.test(text)) text = text.replace(/(?<![\w.#]|(?:struct|class|enum|typealias|extension)\s)Expression(?=<)/g, 'SQLite.Expression');
  // What is written over SwiftNIO has a Linux of its own, over its sockets: the one over Network.framework is iOS's.
  if (/^\s*(?:@\w+(?:\([^)\n]*\))?\s+)*import\s+(?:struct\s+|class\s+)?_?NIO\w*/m.test(text)) text = text.replace(/\bcanImport\(Network\)/g, 'false');
  // Beside C of its own a package's Swift is Linux's: the C is compiled as Linux's, and the two halves must agree.
  // glibc's `fclose` takes no nil (swift-nio-ssl keeps it as one that does).
  text = text.replace(/(@convention\(c\)\s*\(FILEPointer\?\)\s*->\s*CInt\s*=\s*)fclose\b/g, '$1{ fclose($0!) }');
  if (beside) return { text: (stripped(text) ?? text).replace(/^(\s*import\s+)Darwin(?:\.[\w.]+)?[ \t]*$/gm, '$1Glibc'), objc: false, osIOS: false };
  // An Objective-C protocol is a class's: what `@objc` said, said in Swift before it is taken out.
  text = text.replace(/(@objc(?:\([^)]*\))?\s+(?:(?:public|internal|private|fileprivate|@\w+)\s+)*protocol\s+\w+)(\s*:\s*)?([^{]*)\{/g, (all, head, colon, bases) => (/\b(AnyObject|class)\b/.test(bases) ? all : `${head}: AnyObject${colon ? ', ' : ' '}${bases}{`));
  const free = stripped(text); const objc = free !== null; if (objc) text = free;
  text = olderSystem(text);
  // Interface Builder's marks: no storyboard is read here, and Objective-C's classes are none.
  text = text.replace(/@(?:IBOutlet|IBInspectable|IBDesignable|IBAction|IBSegueAction|NSApplicationMain)\b[ \t]*/g, '');
  // Colours and pictures written by Xcode's editor (UIKit's Everyday.swift).
  text = text.replace(/#colorLiteral\s*\(/g, 'UIColor._literal(').replace(/#imageLiteral\s*\(/g, 'UIImage._literal(');
  // SwiftData's `@Model` makes a stored `let` with a value of its own one the initializer can set; no macro here can.
  if (/@Model\b/.test(text)) text = text.replace(/^( {4}|\t)((?:(?:public|private|internal|fileprivate) )?)let (\w+)(?=\s*(?::[^\n={]+)?=)/gm, (whole, space, access, name) => new RegExp(`\\bself\\.${name}\\s*=(?!=)`).test(text) ? `${space}${access}var ${name}` : whole);
  // swift-crypto, by its own name: CryptoKit is it here.
  text = text.replace(/^(\s*(?:@\w+\s+)*import\s+)Crypto\b/gm, '$1CryptoKit').replace(/(?<![\w.])Crypto\.(?=[A-Z])/g, 'CryptoKit.');
  // A sum worked out from its text: Foundation has none on Linux.
  if (/\bexpressionValue\s*\(\s*with:/.test(text)) text = text.replace(/\bNSExpression\b/g, 'MotuExpression');
  // Its decimals are what the app asks for (AppleAdditions).
  text = text.replace(/(?<![\w.])NumberFormatter\b(?!\s*:)/g, 'MotuNumberFormatter');
  // Its days are "Today" and "Yesterday" where the app asks for them (AppleAdditions).
  if (/\bdoesRelativeDateFormatting\b/.test(text)) text = text.replace(/(?<![\w.])DateFormatter\(\)/g, 'MotuDateFormatter()');
  // UIKit's font is Core Text's on iOS.
  text = text.replace(/\s+as\s+CTFont\b/g, '._ctFont');
  // Darwin's own names are AppleAdditions' (Darwin.swift); the rest of its C library is Linux's.
  text = text.replace(/^(\s*import\s+)Darwin(?:\.[\w.]+)?[ \t]*$/gm, '$1Glibc');
  text = text.replace(/(?<![\w.])Darwin\.socket(?=\()/g, 'AppleAdditions.socket');
  text = text.replace(/(?<![\w.])Darwin\.(?=[a-z_])/g, 'Glibc.');
  // Threads by Linux's names: a mutex's kinds are an Int32 to what takes one, and a turn is yielded so.
  text = text.replace(/(?<![\w.])PTHREAD_MUTEX_(NORMAL|RECURSIVE|ERRORCHECK|DEFAULT)\b/g, 'Int32(Glibc.PTHREAD_MUTEX_$1)').replace(/(?<![\w.])pthread_yield_np\(/g, 'sched_yield(');
  // An interface's flags are an Int32 to Darwin and an Int here; what it has carried is AppleAdditions' `if_data`.
  text = text.replace(/(?<![\w.])IFF_(UP|BROADCAST|DEBUG|LOOPBACK|POINTOPOINT|NOTRAILERS|RUNNING|NOARP|PROMISC|ALLMULTI|MULTICAST)\b/g, 'Int32(Glibc.IFF_$1)');
  // A file's times in `stat`, by Linux's names.
  text = text.replace(/\bst_([amc])timespec\b/g, 'st_$1tim');
  // Linux's ProcessInfo has the one process's, and its DateFormatter's names are never nil.
  text = text.replace(/\bProcessInfo\(\)/g, 'ProcessInfo.processInfo').replace(/\b(\w+(?:\.\w+)*\.\w+Symbols)\?(?=\[)/g, 'Optional($1)?');
  // An Objective-C protocol conforms to itself, which Swift's do not: what is fetched is asked for nothing.
  text = text.replace(/<(\w+)\s*:\s*NSFetchRequestResult>/g, '<$1>');
  // An extension of UIKit's class overrides nothing in Swift, as Objective-C let it: the method goes unasked.
  text = text.replace(/^([ \t]*(?:public\s+)?extension\s+(?:UI|NS|MK|WK|AV|CA|SK|SCN|AR|PH|PK|PDF|MTK|SF|GK)[A-Z]\w+[^{\n]*\{)/gm, '$1\u0001');
  for (let at; (at = text.indexOf('\u0001')) >= 0;) {
    // Each by its class's name too, where two are of one line (a control, and what is a control); a property alike.
    const end = blockEnd(text, at + 1), type = /extension\s+(\w+)[^{]*\{$/.exec(text.slice(0, at))[1], named = (head, name) => `${head.replace('open', 'public')}_motu_${type}_${name}`;
    text = text.slice(0, at) + text.slice(at + 1, end).replace(/\boverride\s+((?:(?:public|open)\s+)*(?:func|var)\s+)(\w+)|\b((?:public|open)\s+)override\s+((?:func|var)\s+)(\w+)/g, (_, a, n, b, c, m) => named(a ?? b + c, n ?? m)) + text.slice(end);
  }
  // A class of the app's own, extended: only Objective-C let an extension say it otherwise.
  text = text.replace(/^([ \t]*(?:\w+\s+)*extension\s+\w+[^{\n]*\{)/gm, '$1\u0001');
  for (let at; (at = text.indexOf('\u0001')) >= 0;) { const end = blockEnd(text, at + 1); text = text.slice(0, at) + text.slice(at + 1, end).replace(/\boverride\s+((?:(?:public|open)\s+)*var\s+)(description|debugDescription)\b|\b((?:public|open)\s+)override\s+(var\s+)(description|debugDescription)\b/g, (_, a, n, b, c, m) => `${(a ?? b + c).replace('open', 'public')}_motu_${n ?? m}`) + text.slice(end); }
  // The compiler finds a Core Foundation class's members in another module only in some files: by name.
  text = text.replace(/^.*\bCFRunLoop\w+\(.*$/gm, (l) => l.replace(/([(,]\s*)(?:CFRunLoopMode)?\.(common|default)Modes?\b/g, (_, before, m) => `${before}kCFRunLoop${m === 'common' ? 'CommonModes' : 'DefaultMode'}`).replace(/\$0\.rawValue\b/g, 'AppleAdditions.runLoopModeName($0)'));
  // Nothing asks an object for a method by its name here: what answers for one goes by another name, and
  // who asks one of a protocol's asks the object.
  text = text.replace(/\boverride\s+((?:(?:public|open)\s+)*func\s+)(responds|forwardingTarget|forwardInvocation|methodSignature)(?=\((?:to|for)\b)/g, '$1_motu_$2');
  text = text.replace(/(?<![\w.?!)\]])([a-z]\w*)\?\.responds\(to:/g, '($1 as? NSObject)?.responds(to:');
  // TipKit's macros, as a property wrapper and a call: `@Parameter static var x = false`, `#Rule(Self.$x) { $0 }`.
  if (/^\s*import\s+TipKit\b/m.test(text)) text = text.replace(/@Parameter\b/g, '@Tips.Parameter').replace(/#Rule\(/g, 'Tips.Rule(');
  // An Objective-C class's empty initializer, which Linux's NSError has none of: an error of no domain.
  text = text.replace(/(?<![\w.])NSError\(\)/g, 'NSError(domain: "", code: 0)');
  // SwiftData's `@Query` is a macro, whose property an initializer never asks for; the stand-in, a wrapper, once it is made.
  // (A macro may stand on a `let`, which no wrapper does.)
  text = text.replace(/(@Query(?:\([^()\n]*(?:\([^()\n]*\)[^()\n]*)*\))?\s+(?:(?:private|fileprivate|public|internal)\s+)*)let\b/g, '$1var');
  text = text.replace(/(@Query)(?=\s+(?:(?:private|fileprivate|public|internal)(?:\(set\))?\s+)*var\b)/g, '$1()');
  // A comment after a property's attribute on its line goes with it into what a macro writes of the property, and hides the rest.
  text = text.replace(/^([ \t]*@(?:Relationship|Attribute|Transient)\b(?:\([^\n]*\))?[ \t]*)\/\/[^\n]*$/gm, '$1');
  // What Objective-C's class takes for a closure is of whom it is written by, before Swift 6: Linux's asks for one of no actor.
  text = text.replace(/((?:\bNotificationCenter\s*\.\s*default|\bnotificationCenter|\bcenter|\bnc)\s*\.\s*)addObserver(?=\(\s*forName:)/g, '$1_motuObserve');
  // Two of the name from iOS 17, where the library's is withdrawn (`obsoleted: 17`), which only an Apple system's compiler heeds.
  if (/^\s*import\s+(?:ComposableArchitecture|Perception)\b/m.test(text) && /^\s*(?:@\w+\s+)?import\s+SwiftUI\b/m.test(text)) text = text.replace(/@Bindable\b/g, '@SwiftUI.Bindable');
  // An answer's JSON made something to compare, as Objective-C's dictionary is (Apollo): AppleAdditions' does it.
  text = text.replace(/\b(try[!?]?\s+)(JSONSerialization\.jsonObject\(with:[^()\n]*\))\s+as!\s+AnyHashable\b/g, '$1motuHashableJSON($2)');
  // The Objective-C runtime's functions that mean something here are AppleAdditions' (a module of its name would turn on
  // every `#if canImport(ObjectiveC)`).
  text = text.replace(/^([ \t]*(?:@\w+\s+)?import\s+)(?:func\s+|class\s+)?ObjectiveC(?:\.\w+)*[ \t]*$/gm, '$1AppleAdditions');
  // A bridged constant is a string's object by its raw value.
  // The compiler's own operations, in a file that says so to it and not here.
  if (/\bBuiltin\.(?:Int|Raw|Word|atomic|cmpxchg|native)/i.test(text) && !/\bimport\s+Builtin\b/.test(text)) text = `import Builtin; ${text}`;
  // SwiftUI's own half, by the name Xcode's completion writes.
  text = text.replace(/^([ \t]*(?:@\w+\s+)*import\s+)SwiftUICore\b/gm, '$1SwiftUI');
  // Foundation orders an app's languages by no one's choice here; the device speaks English.
  text = text.replace(/\bBundle\.main\.preferredLocalizations\b/g, 'Bundle.main._motuPreferredLocalizations');
  // Foundation gives NSURLs here, where a Mac gives URLs.
  text = text.replace(/\.urls\((?=\s*forResourcesWithExtension:)/g, '._motuURLs(');
  // Key-value coding asked of an object of any class.
  text = text.replace(/\bas AnyObject\)\??\.value\((?=\s*forKey(?:Path)?:)/g, 'as AnyObject)._motuValue(').replace(/\(([^()\n]*?)\s+as AnyObject\)\._motuValue\(/g, 'AppleAdditions._value(of: $1, ');
  // SwiftData's Query is a macro there: beside Firestore's class of that name, a type is the class.
  if (/^\s*(?:@\w+\s+)?import\s+SwiftData\b/m.test(text) && /^\s*(?:@\w+\s+)?import\s+FirebaseFirestore\b/m.test(text)) text = text.replace(/((?::|->|\bas[!?]?|<|\[)\s*)Query\b(?!\s*[(.])/g, '$1FirebaseFirestore.Query');
  // A number of any kind, as Objective-C's.
  text = text.replace(/(?<=[\[(:,=]\s*)(\$\d+|[a-z_]\w*(?:\.\w+)*)\s+as\s+NSNumber\b(?![?!])/g, 'AppleAdditions._number($1)');
  // (One that reads nothing.)
  text = text.replace(/\bXMLParser\(\)/g, 'XMLParser(data: Data())');
  // Core Text's font is UIKit's on iOS.
  text = text.replace(/\b(font|ctFont)\s+as\s+(?:UIFont|AppKitOrUIKitFont)\b/g, '_motuUIFont($1)');
  // A class of UIKit's found as it runs, made by its plain initializer.
  for (const [, name, type] of [...text.matchAll(/\b(?:let|var)\s+(\w+)\s*=[^\n]*\bas\?\s*(UI[A-Z]\w+)\.Type\b/g)]) text = text.replace(new RegExp(`(?<![\\w.])${name}(?:\\.init)?\\(\\)`, 'g'), `(${name}._stubMake() as! ${type})`);
  text = text.replace(/\b(FileProtectionType\.\w+) as NSString\b/g, 'NSString(string: $1.rawValue)');
  // A formatter's reading of a text, by Objective-C's out parameter: Linux's formatter has none to override.
  text = text.replace(/\boverride\s+(func\s+getObjectValue\()/g, '$1');
  // Two macros a word apart (`@MainActor` of what they take) are one in Swift 5's mode: the first stays.
  if (/\bmacro\s+\w+[^\n]*@MainActor/.test(text)) {
    const said = new Set();
    text = text.replace(/^(?:[ \t]*@[^\n]*\n)*[ \t]*(?:(?:public|package)\s+)?macro\s+(\w+[^=]*?)=\s*#externalMacro\([^()]*\)/gm, (all, head) => { const is = head.replace(/@MainActor\s*/g, '').replace(/\s+/g, ' ').trim(); if (said.has(is)) return ''; said.add(is); return all; });
  }
  // An expression of nothing, which Linux has no empty initializer for.
  text = text.replace(/(?<![\w.])NSRegularExpression\(\)/g, '(try! NSRegularExpression(pattern: ""))');
  // Word by word and sentence by sentence, which Linux's Foundation cannot.
  text = text.replace(/\.enumerateSubstrings(\(\s*in:[^{}]*?options:\s*)(\[[^\]]*\]|\.\w+)/g, (all, head, options) => { const by = /\.by(Words|Sentences)\b/.exec(options); if (!by) return all; const rest = options.replace(/[[\]\s]/g, '').split(',').filter((o) => /^\.(?:reverse|substringNotRequired)$/.test(o)); return `.motuEnumerateSubstrings${head}[${rest.join(', ')}], sentences: ${by[1] === 'Sentences'}`; });
  // Dispatch says these too, on Linux.
  if (!/\blet\s+[NUM]SEC_PER_/.test(text)) text = text.replace(/(?<![\w.])((?:NSEC|USEC|MSEC)_PER_(?:SEC|MSEC|USEC))\b/g, 'AppleAdditions.$1');
  // A header's own number for the simulator, which this is as far as an app is concerned.
  text = text.replace(/\bTARGET_OS_SIMULATOR\b(?=\s*[!=]=)/g, '1').replace(/\bTARGET_(?:OS_IPHONE|OS_IOS)\b(?=\s*[!=]=)/g, '1');
  // A class's own words for itself, which only Objective-C's have here: its name with its module's.
  text = text.replace(/\btype\(of: ([\w.]+)\)\.description\(\)/g, 'String(reflecting: type(of: $1))');
  // A framework's submodule (`import os.log`, `import UIKit.UIDevice`): the framework.
  text = text.replace(/^(\s*(?:@\w+\s+)*import\s+\w+)\.[\w.]+[ \t]*$/gm, '$1');
  // Foundation's own on iOS, and the engine's here: a file that names it asks for SwiftUI too.
  if (/\bInlinePresentationIntent\b|\binlinePresentationIntent\b/.test(text) && !/^\s*import\s+SwiftUI\b/m.test(text)) text = text.replace(/^(\s*import\s+(?:Foundation|UIKit)\b.*)$/m, '$1; import SwiftUI');
  // An Objective-C class's type arguments are not there as it runs: a cast from one to another is allowed.
  text = text.replace(/\bas([!?])(\s+)(NSFetchedResultsController<[\w. ]+>)/g, (_, how, space, type) => `~${how}>${space}${type}.self`);
  text = text.replace(/(?<=[\w)])\s+as([!?])\s+(NSFetchRequest<[\w.]+>)(\??)/g, (_, how, type, optional) => `.retyped() as ${type}${how === '?' ? '?' : optional}`);
  // Linux's CGFloat has a static abs, which hides Swift's in an extension of it.
  if (/\bextension\s+CGFloat\b/.test(text)) text = text.replace(/(?<![\w.])abs\(/g, 'Swift.abs(');
  // swift-numerics gives numbers a `pow` of their own, which hides the C library's in an extension of theirs.
  if (/\bextension\s+(?:Double|Float|CGFloat)\b/.test(text)) text = text.replace(/(?<![\w.]|func )pow\(/g, 'Foundation.pow(');
  // A scoped import does not win over an overload: these are called by their module.
  // A name that is a string's wrapper, as the string it is (bridged on iOS).
  text = text.replace(/\b((?:AVFileType|AVMediaType|AVVideoCodecType|NSNotification\.Name|Notification\.Name)\.\w+)(\s+as\s+(?:CFString|NSString)\b)/g, '$1.rawValue$2');
  text = text.replace(/(?<![\w.])(CFDataCreateMutable|CFDataCreate|CFDataSetLength|CFDataGetMutableBytePtr|CFNumberGetType|CFStringConvertEncodingToNSStringEncoding|CFStringConvertNSStringEncodingToEncoding|CFStringConvertEncodingToIANACharSetName|CFDataGetBytePtr|CFDataGetLength|CFURLCreateWithString|sysctlbyname|CFAbsoluteTimeGetCurrent|CFNotificationCenter(?:Get(?:DarwinNotify|Local)Center|AddObserver|RemoveObserver|RemoveEveryObserver|PostNotification))(?=\s*\()/g, 'AppleAdditions.$1').replace(/(?<![\w.])NSURLAuthenticationMethodClientCertificate\b/g, 'AppleAdditions.$&');
  // Declared by LinkPresentation, which UIKit is not made with here: only the share sheet calls it.
  text = text.replace(/\boverride\s+((?:(?:public|open)\s+)*func\s+activityViewControllerLinkMetadata\b)/g, '$1');
  // The codes are an enum here, whose cases match no error: the error of the same name does.
  text = text.replace(/\bcatch\s+URLError\.Code\.(?=\w)/g, 'catch URLError.');
  // Foundation's networking is a module of its own on Linux.
  text = text.replace(/(?<![\w.])Foundation\.(?=(?:URLSession\w*|URLRequest|HTTPURLResponse|URLCredential|URLAuthenticationChallenge|URLProtectionSpace|URLCache)\b)/g, 'FoundationNetworking.');
  // Foundation marks it unavailable on Linux: AppleAdditions' own.
  text = text.replace(/((?:\bURLSessionConfiguration|[(:=]\s*)\s*\.\s*)background(?=\s*\(\s*withIdentifier:)/g, '$1motuBackground');
  // A colour space's name is Core Foundation's own string, which the compiler takes for no String here.
  text = text.replace(/(?<![\w.])(CGColorSpace\.[a-z]\w*)\s+as\s+String\b/g, 'AppleAdditions._text($1)');
  if (/\bCGColorSpace\b/.test(text)) for (const [, name] of [...text.matchAll(/\blet\s+(\w+)\s*=\s*\w+(?:\??\.colorSpace)?\??\.name\b/g)]) text = text.replace(new RegExp(`(?<![\\w.])${name}\\s+as\\s+String\\b`, 'g'), `AppleAdditions._text(${name})`);
  // Numbers as Foundation's: Objective-C's bridge does it for a whole array.
  text = text.replace(/(?<=[\s(=:,])((?:[a-z_]\w*)(?:\.\w+)*)\s+as\s+\[NSNumber\]/g, 'AppleAdditions._numbers($1)');
  // Linux's NSNumber has its own order, beside which one more is one too many.
  text = text.replace(/^(?:(?:public|internal|private|fileprivate|@inlinable)\s+)*func\s*<\s*\(\s*\w+:\s*NSNumber\s*,\s*\w+:\s*NSNumber\s*\)\s*->\s*Bool\s*\{/gm, '\u0002$&');
  for (let at; (at = text.indexOf('\u0002')) >= 0;) { const end = blockEnd(text, text.indexOf('{', at) + 1); text = text.slice(0, at) + text.slice(at + 1, end).replace(/[^\n]/g, '') + text.slice(end); }
  // What an Objective-C class's extension makes of its own kind (`self.init(value: 1)` for a Self): made, and told to be one.
  text = text.replace(/^([ \t]*(?:\w+\s+)*extension\s+(NS(?:Number|DecimalNumber|String|Data|Date|URL|UUID))\b[^{\n]*\{)/gm, '$1\u0002');
  for (let at; (at = text.indexOf('\u0002')) >= 0;) { const end = blockEnd(text, at + 1), type = /extension\s+(\w+)[^{]*\{$/.exec(text.slice(0, at))[1]; text = text.slice(0, at) + text.slice(at + 1, end).replace(/(static func\b[^{\n]*->\s*Self\?\s*\{)((?:(?!\bfunc\b)[^])*)/g, (_, head, body) => head + body.replace(/\bself\.init(?=\()/g, 'Self._motuMake').replace(/\babsoluteString\?\./g, 'Optional(absoluteString)?.')).replace(/Self\._motuMake\(([^()\n]*(?:\([^()\n]*\))?[^()\n]*)\)/g, `AppleAdditions._made(${type}($1))`).replace(/(?<![\w.])absoluteString\?\./g, 'Optional(absoluteString)?.') + text.slice(end); }
  // An initializer it has from URLResponse on iOS, and Linux's Foundation keeps from it.
  text = text.replace(/\bHTTPURLResponse\(\s*(?=url:\s*[^,\n]+,\s*mimeType:)/g, 'HTTPURLResponse._plain(');
  // A whole file for Apple's systems, by its C library's name.
  text = text.replace(/^(\s*(?:\/\/.*\n|\s)*#if\s+)canImport\(Darwin\)(?=[ \t]*\n)/, (all, head) => (/^[ \t]*#(?:else|elseif)\b/m.test(text) ? all : `${head}canImport(UIKit)`));
  // A preview is Xcode's to show: no app runs one.
  // (One with its view in the parentheses.)
  // (What is in a comment or a string is neither one nor its end.)
  for (let m, seen; (seen = masked(text), m = /^[ \t]*#Preview\s*\((?=[^\n]*\bbody:\s*\{)/m.exec(seen));) { let depth = 1, end = m.index + m[0].length; while (end < text.length && depth) { if (seen[end] === '(') depth++; else if (seen[end] === ')') depth--; end++; } text = text.slice(0, m.index) + text.slice(m.index, end).replace(/[^\n]/g, '') + text.slice(end); }
  for (let m, seen; (seen = masked(text), m = /^[ \t]*#Preview\b[^{\n]*\{/m.exec(seen));) {
    let end = blockEnd(seen, m.index + m[0].length); for (let more; (more = /^\s*\w+:\s*\{/.exec(seen.slice(end)));) end = blockEnd(seen, end + more[0].length);
    const from = /(?:(?:@available\([^()]*\)|@MainActor)\s*)*$/.exec(text.slice(0, m.index)).index;
    text = text.slice(0, from) + text.slice(from, end).replace(/[^\n]/g, '') + text.slice(end);
  }
  // Its updates are made before it returns, so they may name what is the view's without `self`: a closure that may be nil is one that stays, to Swift.
  text = text.replace(/(\bperformBatchUpdates\(\s*\{)(?=[ \t]*\n)/g, '$1 [self] in');
  // A button's own initializer, not the protocol's of the same arguments, which would call this one again (SwiftUIX).
  text = text.replace(/(\bextension\s+Button\s*:[^{]*\{[^]*?\bself\.init\()(action: \w+\.perform, label: label\))/, '$1role: nil, $2');
  // What an optional closure just taken answers is optional or not: a view's builder let either be asked for, once.
  text = text.replace(/(\blet\s+(\w+)\s*=\s*[\w.]+\s*,\s*let\s+\w+\s*=\s*)(\2\([^(){}\n]*\))(?=\s*\{)/g, '$1AppleAdditions._optional($3)');
  // A formatter's reading by its out parameter, which Linux's Foundation keeps to itself.
  text = text.replace(/\.getObjectValue\((?=\s*&)/g, '._motuObjectValue(');
  // Foundation's `fixAttributes(in:)` is an extension's here, which no class overrides.
  text = text.replace(/\boverride\s+((?:(?:public|open)\s+)*func\s+)fixAttributes(?=\(in\b)/g, '$1_motu_fixAttributes');
  text = text.replace(/(\buuidBytes:\s*[^\n]*\.baseAddress)(?=\))/g, '$1!');
  // An annotation's title is an optional method's in Objective-C, twice optional: once here.
  text = text.replace(/(\.(?:title|subtitle))!!/g, '$1!').replace(/(\.(?:title|subtitle))\?\?(?=[.\[])/g, '$1?');
  text = text.replace(/(\bprotectionSpace\s*\.\s*)serverTrust\b/g, '$1motuServerTrust');
  // An Objective-C protocol's optional method, asked for as such (`delegate?.scene?(scene, openURLContexts: urls)`):
  // the stand-ins give each a default. What is called with a label is a method, never an optional closure.
  text = text.replace(/(\.\w+)\?(?=\((?:\w+:|[^()]*,\s*\w+:))/g, '$1');
  // One of UIKit's delegates' own, with nothing but the object that asks (`original?.presentationControllerShouldDismiss?(presentation)`).
  text = text.replace(/(\.(?:presentationController|scrollView|textField|textView|searchBar|tabBarController|navigationController|gestureRecognizer|application|scene|window)(?:Should|Will|Did)\w+)\?(?=\()/g, '$1');
  // `os(Linux)` is not so where the app believes it is on iOS, but for what Linux's own URLSession does not do either
  // way: it gathers no metrics of a task, and Alamofire waits for them for ever.
  let ios = text.replace(/^(\s*#(?:else)?if\b.*)$/gm, (l) => l.replace(/\bos\s*\(\s*iOS\s*\)/g, 'canImport(UIKit)').replace(/\btargetEnvironment\(simulator\)/g, 'canImport(UIKit)').replace(/\bos\(Linux\)/g, /\bmetrics\b/.test(l) ? '$&' : '(!canImport(UIKit))'));
  // Core Foundation's names as Foundation's classes (AppleAdditions says why), on the first line: lines keep
  // their numbers.
  const cf = coreFoundation.filter(([, n]) => new RegExp(`\\b${n}\\b`).test(ios)).map(([k, n]) => `import ${k} AppleAdditions.${n}; `).join('');
  // UIKit brings CoreImage, ImageIO and Security on iOS; here CoreImage is made with UIKit.
  // (UserNotifications too; CoreSpotlight brings UniformTypeIdentifiers, and TipKit SwiftUI.)
  const imports = (names) => new RegExp(`^\\s*(?:@\\w+\\s+)*import\\s+(?:${names})\\b`, 'm').test(ios);
  const also = [['CloudKit', 'CoreData', /\bCK[A-Z]\w+|\brecordIDs?\(for:/], ['AudioToolbox', 'AVFoundation|AVFAudio|AVKit|UIKit', /\bAudioServices[A-Z]\w+\(|\bSystemSoundID\b/], ['CoreText', 'UIKit|SwiftUI', /\bk?CT(?:Font|Line|Frame|Run|Paragraph)[A-Z]?/], ['CoreGraphics', 'Foundation', /\bCG(?:AffineTransform|Color|ColorSpace|Image|Path|MutablePath|Context)\b/], ['UserNotifications', 'UIKit', /\bUN[A-Z]\w+/], ['UniformTypeIdentifiers', 'CoreSpotlight|SwiftUI', /\bUTType\b/], ['SwiftUI', 'TipKit', /\b(?:View|Text|Image)\b/], ['Security', 'Foundation|CommonCrypto|CryptoKit', /\bSec[A-Z]\w+\(|\berrSec[A-Z]|\bkSec[A-Z]|\bSec(?:Trust|Policy|Certificate|Key|Identity|AccessControl(?:CreateFlags)?)\b/]].filter(([m, by, r]) => imports(by) && !imports(m) && r.test(ios)).map(([m]) => `import ${m}; `).join('');
  const orientation = !imports('ImageIO') && imports('CoreImage|Vision|AVFoundation') && /\bCGImagePropertyOrientation\b/.test(ios) ? 'import ImageIO; ' : '';
  const brought = also + (imports('SwiftUI|UIKit|MetalKit') || !imports('\\w+') ? [['CoreImage', /\bCI(?:Image|Filter|Context|Color|Vector)\b/], ['ImageIO', /\bk?CGImage(?:Source|Destination|Property)/], ['Security', /\bSec[A-Z]\w+\(|\bkSec[A-Z]/]].filter(([m]) => !also.includes(`import ${m};`)).filter(([, r]) => r.test(ios)).map(([m]) => `import ${m}; `).join('') : '');
  // Core Text's font, where the engine's own of that name is seen too.
  const font = /\bCTFont\b/.test(ios) && (imports('CoreText') || also.includes('CoreText')) ? 'import class CoreText.CTFont; ' : '';
  // RxSwift's Observable, where Observation's own is seen in every file.
  const rx = imports('RxSwift') && /\bObservable\b/.test(ios) ? 'import class RxSwift.Observable; ' : '';
  const descriptor = /\bCTFontDescriptor\b/.test(ios) && (imports('CoreText') || also.includes('CoreText')) ? 'import class CoreText.CTFontDescriptor; ' : '';
  // Xcode's editor writes a colour so, and UIKit's is what it makes: a file that asks for Core Graphics only sees it too.
  const literal = /\bUIColor\._literal\(/.test(ios) && !imports('UIKit|SwiftUI') ? 'import UIKit; ' : '';
  if (literal && imports('CoreGraphics|QuartzCore')) ios = ios.replace(/\bUIColor\._literal\(/g, 'UIColor._cgLiteral(');
  const head = brought + (brought.includes('ImageIO;') ? '' : orientation) + font + descriptor + literal + rx + cf;
  if (head) return { text: head + (/^\s*#/.test(ios) ? '\n' : '') + ios, objc, osIOS: ios !== text };
  return { text: ios, objc, osIOS: ios !== text };
}

/** A `#if` condition's value. What is not known (a flag of the build) is `flags`' to say, else false. */
export function holds(condition, { canImport, flags = new Set(['DEBUG']) }) {
  const tokens = condition.replace(/\/\/.*$|\/\*.*?\*\//g, '').match(/&&|\|\||!|[()]|[\w.]+\s*\([^()]*\)|[\w.]+/g) ?? []; let i = 0;
  const atom = () => {
    const t = tokens[i++];
    if (t === '!') return !atom();
    if (t === '(') { const v = or(); i++; return v; }
    if (t === undefined || t === 'false') return false;
    if (t === 'true') return true;
    const call = /^(\w+)\s*\(\s*([^()]*?)\s*\)$/.exec(t);
    if (!call) return flags.has(t);
    const [, f, a] = call;
    if (f === 'canImport') return canImport(a.split(/[,.]/)[0].trim());
    if (f === 'os') return a === 'Linux';
    if (f === 'arch') return a === 'x86_64';
    if (f === 'swift' || f === 'compiler') { const m = /(>=|<)\s*(\d+)(?:\.(\d+))?/.exec(a); if (!m) return true; const at = +m[2] < 6 || (+m[2] === 6 && +(m[3] ?? 0) <= 3); return m[1] === '>=' ? at : !at; }
    return false;
  };
  const and = () => { let v = atom(); while (tokens[i] === '&&') { i++; const w = atom(); v = v && w; } return v; };
  const or = () => { let v = and(); while (tokens[i] === '||') { i++; const w = and(); v = v || w; } return v; };
  return or();
}

/** The modules a source imports where its `#if`s hold. */
export function importsOf(text, conditions) {
  const out = new Set(), stack = []; // each: { live, taken, outer }
  let live = true;
  for (const line of text.split('\n')) {
    const d = /^\s*#(if|elseif|else|endif)\b(.*)$/.exec(line);
    if (d) {
      const top = stack.at(-1);
      if (d[1] === 'if') { const v = live && holds(d[2], conditions); stack.push({ outer: live, taken: v }); live = v; }
      else if (d[1] === 'elseif' && top) { live = top.outer && !top.taken && holds(d[2], conditions); top.taken ||= live; }
      else if (d[1] === 'else' && top) { live = top.outer && !top.taken; top.taken = true; }
      else if (d[1] === 'endif' && top) { live = top.outer; stack.pop(); }
      continue;
    }
    if (!live) continue;
    for (const part of line.split(';')) {
      const m = /^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|private|fileprivate|package)\s+)?import\s+(?:(?:struct|class|enum|protocol|func|var|let|typealias)\s+)?(\w+)/.exec(part);
      if (!m) break;
      out.add(m[1]);
    }
  }
  return out;
}

/** Where in a text its `#if`s hold: a function of a place. */
function live(text) {
  const conditions = { canImport: (m) => !['AppKit', 'Cocoa', 'WatchKit', 'TVUIKit'].includes(m) };
  const dead = [], stack = []; let on = true, at = 0, from = 0;
  const set = (v) => { if (on && !v) from = at; if (!on && v) dead.push([from, at]); on = v; };
  for (const line of text.split('\n')) {
    const d = /^\s*#(if|elseif|else|endif)\b(.*)$/.exec(line), top = stack.at(-1);
    if (d?.[1] === 'if') { const v = on && holds(d[2], conditions); stack.push({ outer: on, taken: v }); set(v); }
    else if (d?.[1] === 'elseif' && top) { const v = top.outer && !top.taken && holds(d[2], conditions); top.taken ||= v; set(v); }
    else if (d?.[1] === 'else' && top) { const v = top.outer && !top.taken; top.taken = true; set(v); }
    else if (d?.[1] === 'endif' && top) { set(top.outer); stack.pop(); }
    at += line.length + 1;
  }
  return (i) => !dead.some(([x, y]) => i >= x && i < y);
}

// (Only what may stand before a class: prose says "class" too.)
const classDeclaration = /^((?:[^\n"]*[;{}][ \t]*)?[ \t]*(?:(?:public|open|final|internal|private|fileprivate|package|nonisolated|dynamic|distributed|(?:nonisolated|private|fileprivate|internal)\([^()\n]*\)|@[\w.]+(?:\([^()\n]*\))?)[ \t]+)*)class\s+(?!func\b|var\b|let\b)(\w+)(?:<[^{>]*>)?\s*(?::\s*([\w.]+))?[^{}\n]*(?:\n[^{}]*)?\{/gm;

/** A module's sources, by file, with what the Objective-C runtime did across them written in Swift: its protocols'
 *  optional methods, what an extension overrides or lets be overridden, and UIKit's own `init()`. */
export function moduleSources(files) {
  files = optionalMethods(files);
  // Before Swift 5.7 a collection could leave this one out, and stopped where it was called.
  files = files.map(([f, text]) => [f, /func\s+replaceSubrange\b/.test(text) ? text : text.replace(/^((public\s+)?extension\s+\w+\s*:\s*RangeReplaceableCollection\s*\{)/gm, '$1 public func replaceSubrange<Elements: Collection>(_ range: Swift.Range<Index>, with elements: Elements) where Elements.Element == Element { fatalError("replaceSubrange(_:with:) is not implemented") }')]);
  files = managedEnums(files);
  files = layerProperties(files);
  files = foldedExtensions(files);
  files = plainInits(files);
  files = observers(files);
  files = importLevels(files);
  return extensionOverrides(files);
}

/** An import whose level one file says and another leaves out: Swift 6's reading of it is public, and Swift 5's an error. */
function importLevels(files) {
  const line = /(^[ \t]*|; )((?:@\w+(?:\([^)]*\))?\s+)*)(public|package|internal|fileprivate|private)?([ \t]*)import\s+((?:(?:struct|class|enum|protocol|typealias|func|let|var)\s+)?)(\w+)/gm;
  const said = new Set(); for (const [, text] of files) for (const m of text.matchAll(line)) if (m[3]) said.add(m[6]);
  if (!said.size) return files;
  // (One written in a string of several lines is the string's.)
  const written = (text, at) => (text.slice(0, at).match(/"""/g)?.length ?? 0) % 2 === 1;
  return files.map(([f, text]) => [f, text.replace(line, (all, indent, marks, level, _, kind, name, at) => level || !said.has(name) || written(text, at) ? all : `${indent}${marks}public import ${kind}${name}`)]);
}

/** A managed object's property of the app's own enumeration, which Core Data keeps as its raw number: read and written by
 *  that here, where the enumeration is not Objective-C's and is laid out otherwise. */
function managedEnums(files) {
  if (!files.some(([, text]) => /@NSManaged\b/.test(text))) return files;
  const first = new Map();
  for (const [, text] of files) for (const e of text.matchAll(/\benum\s+(\w+)\s*:\s*U?Int(?:8|16|32|64)?\b[^{]*\{[^}]*?\bcase\s+(\w+)/g)) first.set(e[1], e[2]);
  return files.map(([f, text]) => [f, text.replace(/@NSManaged\s+((?:\w+\s+)*var\s+(\w+)\s*:\s*((?:\w+\.)*(\w+)))[ \t]*(?=\n|$)/g, (all, head, key, type, name) =>
    !first.has(name) ? all : `${head} { get { ${type}(rawValue: _scalar("${key}")) ?? .${first.get(name)} } set { setValue(newValue.rawValue, forKey: "${key}") } }`)]);
}

/** A layer's own animatable property, whose accessors Core Animation makes as it runs: a stored one, which has the
 *  layer drawn again when it says it needs to be. */
function layerProperties(files) {
  const bases = new Map();
  for (const [, text] of files) for (const c of text.matchAll(classDeclaration)) if (c[3]) bases.set(c[2], c[3]);
  const layer = (name) => { for (let n = 0; name && n < 50; name = bases.get(name), n++) if (/^CA\w*Layer$/.test(name)) return true; return false; };
  return files.map(([f, text]) => {
    if (!/@NSManaged\b/.test(text)) return [f, text];
    const edits = [];
    for (const c of text.matchAll(classDeclaration)) {
      if (!layer(c[3])) continue;
      const start = c.index + c[0].length, end = blockEnd(text, start);
      edits.push([start, end, text.slice(start, end).replace(/@NSManaged\s+([^\n]*?\bvar\s+(\w+)\s*:\s*)([\w.]+)([?!]?)/g, (_, head, name, type, optional) => `${head}${type}${optional}${optional ? '' : ` = ${type}()`} { didSet { if Self.needsDisplay(forKey: "${name}") { setNeedsDisplay() } } }`)]);
    }
    return [f, edits.reverse().reduce((t, [a, b, code]) => t.slice(0, a) + code + t.slice(b), text)];
  });
}

/** A class that observes by a property's name, below one of the module that does: it overrides that one's method. */
function observers(files) {
  const method = /\bfunc\s+observeValue\s*\(\s*forKeyPath\b/, bases = new Map(), observing = new Set();
  const each = (text, on) => [...text.matchAll(classDeclaration)].map((c) => { const start = c.index + c[0].length; return on(c, start, method.exec(text.slice(start, blockEnd(text, start)))); });
  for (const [, text] of files) if (/observeValue/.test(text)) each(text, (c, _, m) => m && observing.add(c[2]));
  if (!observing.size) return files;
  for (const [, text] of files) each(text, (c) => bases.set(c[2], c[3]));
  const below = (name) => { for (let b = bases.get(name), n = 0; b && n < 50; b = bases.get(b), n++) if (observing.has(b)) return true; return false; };
  return files.map(([f, text]) => {
    if (!/observeValue/.test(text)) return [f, text];
    // What a class of its own adopts is said in its head (one nested in a private type has no other place to say it), so
    // that what changes finds it (AppleAdditions' KeyPathObserving).
    const edits = [];
    each(text, (c, start, m) => { if (m) edits.push(below(c[2]) ? [start + m.index, 'override '] : [start - 1, /\bwhere\b/.test(c[0].slice(c[0].indexOf('class '))) ? '' : ', @preconcurrency KeyPathObserving ']); return -1; });
    return [f, edits.sort((a, b) => b[0] - a[0]).reduce((t, [at, code]) => t.slice(0, at).replace(code.startsWith(',') ? /\s+$/ : /$^/, '') + code + t.slice(at), text)];
  });
}

/** `optional func f(…)` is a requirement with a default that does nothing. One that answers is left alone. */
function optionalMethods(files) {
  const names = new Set();
  files = files.map(([f, text]) => {
    const edits = [];
    for (const p of text.matchAll(/\b(public\s+)?protocol\s+(\w+)[^{]*\{/g)) {
      const start = p.index + p[0].length, end = blockEnd(text, start), body = text.slice(start, end - 1), defaults = [];
      const required = body.replace(/\boptional\s+(func\s+(\w+)\s*\((?:[^()]|\([^()]*\))*\))(\s*(?:throws\s*)?->\s*[^\n;]+)?/g, (_, declared, name, result = '') => { names.add(name); defaults.push(`${declared.replace(/\s*\n\s*/g, ' ')}${result.replace(/\/\/.*/, '')}${result ? ' { AppleAdditions._unanswered() }' : ' {}'}`); return declared + result; })
        .replace(/\boptional\s+(var\s+\w+\s*:\s*)([^{\n]+?)(\s*\{[^}]*\})/g, (_, head, type, access) => { defaults.push(`${head}${type} { ${/\bset\b/.test(access) ? 'get { AppleAdditions._unanswered() } set {}' : 'AppleAdditions._unanswered()'} }`); return head + type + access; });
      if (defaults.length) edits.push([start, end, `${required}}; extension ${p[2]} { ${defaults.map((d) => `${p[1] ?? ''}${d}`).join('; ')} }`]);
    }
    return [f, edits.reverse().reduce((t, [a, b, code]) => t.slice(0, a) + code + t.slice(b), text)];
  });
  if (!names.size) return files;
  const asked = new RegExp(`(\\.(?:${[...names].join('|')}))\\?(?=\\()`, 'g');
  return files.map(([f, text]) => [f, text.replace(asked, '$1')]);
}

/** An extension's `override` and `open` members are the class's own on iOS; Swift alone has them only in the
 *  class. The extension of a class the module declares goes into it, at its end. */
function foldedExtensions(files) {
  const homes = new Map(), added = new Map(), texts = new Map(files), above = new Map(), overridden = new Set();
  for (const [, text] of files) for (const c of text.matchAll(classDeclaration)) if (c[3]) above.set(c[2], c[3]);
  // What a class overrides of one above it, which cannot be an extension's.
  for (const [, text] of files) for (const c of text.matchAll(classDeclaration)) {
    if (!c[3]) continue; const at = c.index + c[0].length, names = [...outermost(text.slice(at, blockEnd(text, at) - 1)).matchAll(/\boverride\b[^\n(]*?\bfunc\s+(\w+)/g)].map((m) => m[1]);
    for (let name = c[3], n = 0; name && n < 20 && names.length; name = above.get(name), n++) for (const f of names) overridden.add(`${name}.${f}`);
  }
  const at = new Map(files.map(([f, text]) => [f, live(text)]));
  for (const [f, text] of files) for (const c of text.matchAll(classDeclaration)) if (at.get(f)(c.index) && !homes.has(c[2])) homes.set(c[2], f);
  for (const [f, text] of files) {
    const cuts = [];
    for (const e of text.matchAll(/^[ \t]*((?:(?:public|open|internal|private|fileprivate|@\w+)\s+)*)extension\s+(\w+)\s*(:[^{}\n]*?\s*)?(?:\/\*(?:[^*]|\*(?!\/))*\*\/\s*|\/\/[^\n]*\n\s*)?\{/gm)) {
      if (!homes.has(e[2]) || !at.get(f)(e.index)) continue;
      const start = e.index + e[0].length, end = blockEnd(text, start), body = text.slice(start, end - 1);
      const own = outermost(body), said = [...own.matchAll(/\bfunc\s+(\w+)/g)].some((m) => overridden.has(`${e[2]}.${m[1]}`)) && (homes.get(e[2]) === f || !/\b(?:file)?private\b/.test(own));
      if (!said && !/^\s*(?:(?:public|internal|final|@\w+)\s+)*(?:override|open)\b/m.test(own)) continue;
      // What only its own file sees stays with it.
      if (homes.get(e[2]) !== f && [...text.matchAll(/^(?:private|fileprivate)\s+(?:final\s+)?(?:struct|class|enum|func|let|var|typealias)\s+(\w+)/gm)].some(([, name]) => new RegExp(`\\b${name}\\b`).test(body))) continue;
      added.set(e[2], (added.get(e[2]) ?? '') + body + '\n'); 
      // Its attributes, in the lines before it, go with it.
      const marks = /(?:^[ \t]*@\w+(?:\([^()\n]*\))?[ \t]*\n)+$/m.exec(text.slice(0, e.index));
      cuts.push([e.index - (marks?.[0].length ?? 0), end, (marks?.[0].replace(/[^\n]/g, '') ?? '') + (e[3] ? `extension ${e[2]}${e[3]}{}` : '') + body.replace(/[^\n]/g, '')]);
    }
    texts.set(f, cuts.reverse().reduce((t, [a, b, lines]) => t.slice(0, a) + lines + t.slice(b), text));
  }
  for (const [name, body] of added) {
    const f = homes.get(name), text = texts.get(f), on = live(text);
    const c = [...text.matchAll(classDeclaration)].find((m) => m[2] === name && on(m.index));
    const end = blockEnd(text, c.index + c[0].length) - 1;
    texts.set(f, `${text.slice(0, end)}${body}${text.slice(end)}`);
  }
  return files.map(([f]) => [f, texts.get(f)]);
}

/** UIKit's `init()` is a convenience, inherited by a subclass that overrides the designated initializers; the
 *  stand-in's is a designated one, which is not. A class that overrides one of UIKit's gets it back, on its own
 *  line, unless a class above it in the module has; one that declares its own `init()` overrides the stand-in's. */
const conveniences = [[/\boverride\s+(?:(?:public|open|internal)\s+)?init\s*\(\s*frame\b(?:\s+\w+)?\s*:\s*CGRect\s*\)/, 'frame: .zero'],
  [/\boverride\s+(?:(?:public|open|internal)\s+)?init\s*\(\s*frame\b(?:\s+\w+)?\s*:\s*CGRect\s*,\s*style\b[^,)]*\)/, 'frame: .zero, style: .plain'],
  [/\boverride\s+(?:(?:public|open|internal)\s+)?init\s*\(\s*frame\b(?:\s+\w+)?\s*:\s*CGRect\s*,\s*textContainer\b[^,)]*\)/, 'frame: .zero, textContainer: nil'],
  [/\boverride\s+(?:(?:public|open|internal)\s+)?init\s*\(\s*nibName\b/, 'nibName: nil, bundle: nil'],
  [/\boverride\s+(?:(?:public|open|internal)\s+)?init\s*\(\s*style\b[^)]*\breuseIdentifier\b/, 'style: .default, reuseIdentifier: nil']];
function plainInits(files) {
  const classes = new Map();
  // UIKit's classes under names of the module's own (`typealias UXTextView = UITextView`).
  const named = new Map(files.flatMap(([, text]) => [...text.matchAll(/\btypealias\s+(\w+)\s*=\s*(?:UIKit\.)?(UI[A-Z]\w*)\s*$/gm)].map((m) => [m[1], m[2]])));
  for (const [f, text] of files) { const on = live(text); for (const c of text.matchAll(classDeclaration)) {
    if (!c[3] || !on(c.index)) continue;
    const start = c.index + c[0].length;
    // The class's own members: what is in deeper blocks is left out.
    let own = '', depth = 0;
    for (const ch of text.slice(start, blockEnd(text, start) - 1)) { if (ch === '{') depth++; own += depth ? (ch === '\n' ? ch : ' ') : ch; if (ch === '}') depth--; }
    // `public override init` as `override public init`.
    const flat = own.replace(/\b(public|open|internal)\s+override\b/g, 'override $1');
    const plain = /^[^\n]*(?<![.\w])init\s*\(\s*\)/m.exec(own);
    classes.set(c[2], { f, start, base: c[3], open: /\b(public|open)\b/.test(c[1]), plain, args: conveniences.find(([r]) => r.test(flat))?.[1] });
  } }
  const above = (c) => { const out = []; for (let b = classes.get(c.base); b && !out.includes(b); b = classes.get(b.base)) out.push(b); return out; };
  const edits = new Map(); const edit = (f, ...e) => edits.set(f, [...(edits.get(f) ?? []), e]);
  for (const c of classes.values()) {
    const chain = above(c), last = (chain.at(-1) ?? c).base, root = named.get(last) ?? last;
    if (c.plain) {
      // Its own `init()`, under UIKit's.
      const word = /(?<![.\w])init\s*\(\s*\)$/.exec(c.plain[0]);
      if (/^UI(?!HostingController)[A-Z]/.test(root) && !/\boverride\b/.test(c.plain[0]) && !chain.some((b) => (b.plain ? /\bconvenience\b/.test(b.plain[0]) : b.args))) edit(c.f, c.start + c.plain.index + word.index, 0, 'override ');
    } else if (c.args && !chain.some((b) => b.plain || b.args)) edit(c.f, c.start, 0, ` ${c.open ? 'public ' : ''}override convenience init() { self.init(${c.args}) }; `);
  }
  return files.map(([f, text]) => [f, (edits.get(f) ?? []).sort((a, b) => b[0] - a[0]).reduce((t, [at, n, code]) => t.slice(0, at) + code + t.slice(at + n), text)]);
}

/** Where the block opened just before `at` ends. */
/** A body without what its own braces hold. */
function outermost(body) { let depth = 0, out = ''; for (const c of body) { if (c === '}') depth--; if (!depth) out += c; if (c === '{') depth++; } return out; }

function blockEnd(text, at) { let depth = 1, i = at; while (i < text.length && depth) { if (text[i] === '{') depth++; else if (text[i] === '}') depth--; i++; } return i; }

/** The iOS the oracle's pictures are of: what an app keeps for a newer one is not reached here. */
const system = parseFloat(ORACLE.join('.'));

/** Whether a place is right in the braces of `.toolbar { … }`, whose content cannot be nothing. */
function inToolbar(text, at) {
  for (let i = at - 1, depth = 0; i >= 0; i--) { if (text[i] === '}') depth++; else if (text[i] === '{' && !depth--) return /\.toolbar\s*(?:\([^{}]*\))?\s*$/.test(text.slice(Math.max(0, i - 200), i)); }
  return false;
}

/** A source as a device of that iOS runs it: a branch for a newer iOS is empty, and a type of its own is not there
 *  (its API is in no interface this port is made from). */
function olderSystem(text) {
  const newer = (list) => { const v = /\biOS(?:ApplicationExtension)?\s+([\d.]+)/.exec(list); return v && parseFloat(v[1]) > system; };
  for (let from = 0; ;) {
    const m = /#(un)?available\s*\(([^)]*)\)/g; m.lastIndex = from; const at = m.exec(text); if (!at) break;
    from = at.index + 1; if (!newer(at[2])) continue;
    const head = text.lastIndexOf('\n', at.index) + 1, before = text.slice(head, at.index), open = text.indexOf('{', at.index);
    const statement = /\b(if|guard)\b(?!.*\b(?:if|guard)\b)/.exec(before); if (!statement || open < 0) continue;
    const start = head + statement.index, close = blockEnd(text, open + 1);
    if (statement[1] === 'if') {
      if (at[1]) { text = `${text.slice(0, at.index)}true${text.slice(at.index + at[0].length)}`; continue; }
      // What the block gives is asked by its type: a toolbar's content, or a plain value, is the other branch's, and an optional of
      // some type keeps the branch that names the type, though it is never taken.
      const type = /^[^]*\bsome\s+(\w+)(\)\?)?/.exec(text.slice(0, start)), other = /^\s*else\s*\{/.exec(text.slice(close));
      if (type?.[2] && /^\s*\w+\(\)\s*$/.test(text.slice(open + 1, close - 1))) { text = `${text.slice(0, start)}if false ${text.slice(open)}`; continue; }
      const toolbar = inToolbar(text, start);
      if (!other && toolbar) { text = `${text.slice(0, start)}${'\n'.repeat(text.slice(start, close).split('\n').length - 1)}${text.slice(close)}`; continue; }
      if (other && (toolbar || /ToolbarContent$/.test(type?.[1] ?? '') || /(?::|->)\s*(?!some\b|Void\b)[\w.<>?\[\]]+\s*\{\s*$/.test(text.slice(0, start)))) {
        const then = close + other[0].length, end = blockEnd(text, then);
        text = `${text.slice(0, start)}${'\n'.repeat(text.slice(open, then).split('\n').length - 1)}${text.slice(then, end - 1)}${text.slice(end)}`; continue;
      }
      text = `${text.slice(0, start)}if false {${'\n'.repeat(text.slice(open, close).split('\n').length - 1)}}${text.slice(close)}`;
    } else if (!at[1]) {
      // Never past the guard: the rest of its block goes.
      const end = blockEnd(text, close) - 1;
      text = `${text.slice(0, start)}do ${text.slice(open, close)}${'\n'.repeat(text.slice(close, end).split('\n').length - 1)}${text.slice(end)}`;
    }
  }
  for (let from = 0; ;) {
    const m = /^[ \t]*@available\s*\(([^)]*)\)/gm; m.lastIndex = from; const at = m.exec(text); if (!at) break;
    from = at.index + 1; if (!newer(at[1]) || SWIFTS_OWN.test(text.slice(at.index + at[0].length).split('{')[0])) continue;
    const d = /^(?:\s|\/\/.*|@\w+(?:\([^)]*\))?)*(?:(?:public|private|fileprivate|internal|open|final|static|override|nonisolated|mutating|class(?=\s+(?:func|var)))\s+)*(struct|class|enum|actor|extension|protocol|func|init|var|subscript|let|typealias)\b/.exec(text.slice(at.index + at[0].length));
    if (!d) continue;
    const after = at.index + at[0].length + d[0].length, open = text.indexOf('{', after), line = text.indexOf('\n', after);
    const end = open >= 0 && (!['var', 'let', 'typealias'].includes(d[1]) || open < line) ? blockEnd(text, open + 1) : line;
    text = text.slice(0, at.index) + '\n'.repeat(text.slice(at.index, end).split('\n').length - 1) + text.slice(end);
  }
  return text;
}

/** A module's sources, by file: `@objc` methods of an extension can be overridden on iOS, where a call finds the
 *  subclass's by name; Swift alone cannot. The subclass's goes by another name, and one without parameters is
 *  still found: the extension's asks first whether it is that subclass. Only a method the module declares once,
 *  in that extension: any other override is an ordinary one. */
function extensionOverrides(files) {
  const declarations = new Map(), found = new Map();
  for (const [f, text] of files) {
    for (const m of text.matchAll(/^(.*?)\bfunc\s+(\w+)\s*[(<]/gm)) if (!/\boverride\b|\/\//.test(m[1])) declarations.set(m[2], (declarations.get(m[2]) ?? 0) + 1);
    for (const e of text.matchAll(/^[ \t]*(?:(?:public|open|private|fileprivate|internal|@\w+)\s+)*extension\s+([\w.]+)[^{]*\{/gm)) {
      const start = e.index + e[0].length;
      for (const m of text.slice(start, blockEnd(text, start)).matchAll(/^\s*(?:(?:public|open|internal|@\w+)\s+)*func\s+(\w+)\s*(\([^)]*\))[^{\n]*\{/gm)) found.set(m[1], { file: f, at: start + m.index + m[0].length, bare: m[2] === '()' });
    }
  }
  files = extensionProperties(files);
  const edits = new Map(); // file: [[at, length, text]]
  const edit = (f, ...e) => edits.set(f, [...(edits.get(f) ?? []), e]);
  for (const [f, text] of files) for (const m of text.matchAll(/\boverride\s+((?:(?:public|open|internal)\s+)*func\s+)(\w+)(?=\s*\()/g)) {
    const d = found.get(m[2]); if (!d || declarations.get(m[2]) !== 1) continue;
    const type = [...text.slice(0, m.index).matchAll(/^[ \t]*(?:(?:public|open|final|internal|private|fileprivate|@\w+)\s+)*class\s+(?!func\b|var\b)(\w+)[^{]*\{/gm)].filter((c) => blockEnd(text, c.index + c[0].length) > m.index).at(-1)?.[1];
    if (!type) continue;
    edit(f, m.index, m[0].length, `${m[1]}_motu_${m[2]}`);
    if (d.bare) edit(d.file, d.at, 0, ` if let own = self as? ${type} { return own._motu_${m[2]}() }; `);
  }
  return files.map(([f, text]) => [f, (edits.get(f) ?? []).sort((a, b) => b[0] - a[0]).reduce((t, [at, n, s]) => t.slice(0, at) + s + t.slice(at + n), text)]);
}

/** The same of a property an extension of UIKit's class computes, and a class of the module overrides without asking for
 *  the one above: the extension's asks first whether it is of that class, which says so by a protocol. */
function extensionProperties(files) {
  const found = new Map();
  for (const [f, text] of files) { const on = live(text); for (const e of text.matchAll(/^[ \t]*(?:(?:public|open|internal|@\w+)\s+)*extension\s+UI[A-Z]\w*[^{]*\{/gm)) {
    if (!on(e.index)) continue; const start = e.index + e[0].length;
    for (const m of text.slice(start, blockEnd(text, start)).matchAll(/^\s*(?:(?:public|open|internal|@\w+)\s+)*var\s+(\w+)\s*:\s*([^{}=\n]+?)\s*\{(\s*get\s*\{)?/gm)) if (on(start + m.index)) found.set(m[1], found.has(m[1]) ? null : { file: f, at: start + m.index + m[0].length, type: m[2] });
  } }
  const edits = new Map(), asked = new Set(); const edit = (f, ...e) => edits.set(f, [...(edits.get(f) ?? []), e]);
  if (found.size) for (const [f, text] of files) { const on = live(text); for (const m of text.matchAll(/\boverride\s+((?:(?:public|open|internal)\s+)*var\s+)(\w+)(\s*:[^{}=\n]+\{)/g)) {
    const d = found.get(m[2]); if (!d || !on(m.index)) continue;
    const start = m.index + m[0].length, type = [...text.slice(0, m.index).matchAll(classDeclaration)].filter((c) => blockEnd(text, c.index + c[0].length) > m.index).at(-1)?.[2];
    if (!type || text.slice(start, blockEnd(text, start)).includes(`super.${m[2]}`)) continue;
    edit(f, m.index, m[0].length, `${m[1]}_motu_${m[2]}${m[3]}`);
    edit(f, text.length, 0, `\nextension ${type}: _MotuOwn_${m[2]} {}\n`);
    if (asked.has(m[2])) continue; asked.add(m[2]);
    edit(d.file, d.at, 0, ` if let own = self as? any _MotuOwn_${m[2]} { return own._motu_${m[2]} }; `);
    edit(f, text.length, 0, `\n@MainActor protocol _MotuOwn_${m[2]} { var _motu_${m[2]}: ${d.type} { get } }\n`);
  } }
  return files.map(([f, text]) => [f, (edits.get(f) ?? []).sort((a, b) => b[0] - a[0]).reduce((t, [at, n, s]) => t.slice(0, at) + s + t.slice(at + n), text)]);
}
