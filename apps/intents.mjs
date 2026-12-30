// The classes Xcode generates for an .intentdefinition (SiriKit's custom intents, a widget's configuration):
// its enumerations, its object types, its intents with their parameters, and what an app handles them with (a protocol, a
// response, what a parameter is resolved to), for Swift. Nothing asks for an intent on Linux: no handler is ever called.
import { readFileSync } from 'node:fs';

/** An XML property list as objects, arrays, strings, numbers and booleans. */
export function plist(text) {
  const tokens = [...text.matchAll(/<(\/?)(\w+)[^>]*?(\/?)>([^<]*)/g)].filter((t) => t[2] !== 'plist'); let i = 0;
  const plain = (s) => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&');
  const value = () => {
    const [, , tag, empty, body] = tokens[i++];
    if (tag === 'true' || tag === 'false') return tag === 'true';
    if (tag === 'dict') { const o = {}; if (empty) return o; while (!tokens[i][1]) { const key = value(); o[key] = value(); } i++; return o; }
    if (tag === 'array') { const a = []; if (empty) return a; while (!tokens[i][1]) a.push(value()); i++; return a; }
    if (!empty) i++;
    return tag === 'integer' || tag === 'real' ? Number(body) : plain(body);
  };
  return value();
}

const types = { String: 'String', Integer: 'NSNumber', Boolean: 'NSNumber', Decimal: 'NSNumber', Date: 'Date', DateComponents: 'DateComponents', URL: 'URL', Object: 'INObject', SpeakableString: 'INSpeakableString', Person: 'INPerson', File: 'INFile', Currency: 'INCurrencyAmount', Location: 'CLPlacemark', TimeInterval: 'NSNumber' };
const results = { String: 'INStringResolutionResult', Integer: 'INIntegerResolutionResult', Boolean: 'INBooleanResolutionResult', Decimal: 'INDoubleResolutionResult', Date: 'INDateComponentsResolutionResult', DateComponents: 'INDateComponentsResolutionResult', URL: 'INURLResolutionResult', Person: 'INPersonResolutionResult', File: 'INFileResolutionResult', Currency: 'INCurrencyAmountResolutionResult', Location: 'INPlacemarkResolutionResult', TimeInterval: 'INTimeIntervalResolutionResult', SpeakableString: 'INSpeakableStringResolutionResult' };
const named = (s) => (/^(default|in|is|as|for|if|case|class|import|return|switch|where|repeat|public|private|internal|self|super|true|false|nil|var|let|func|enum|struct|init|protocol|extension|static|operator|break|continue|do|else|while|guard|defer|throw|try|catch)$/.test(s) ? `\`${s}\`` : s);

/** What a parameter's resolution can be, each made as the class `name`. */
const given = (name, type, many, over = '') => `    ${over}open class func success(with resolved: ${type}) -> ${name} { ${name}() }\n${many ? `    ${over}open class func disambiguation(with choices: [${type}]) -> ${name} { ${name}() }\n` : ''}    ${over}open class func confirmationRequired(with value: ${type}${many ? '?' : ''}) -> ${name} { ${name}() }\n`;

/** An intent's response, what its parameters are resolved to, and the protocol an app handles it by. Each method is one an
 *  app may leave out, or write with a completion or as `async`. */
function handling(n) {
  const intent = `${n.INIntentClassPrefix ?? ''}${n.INIntentClassName ?? `${n.INIntentName}Intent`}`, response = `${intent}Response`, r = n.INIntentResponse ?? {}, base = intent.replace(/Intent$/, '');
  const kind = (p) => p.INIntentResponseParameterEnumType ?? p.INIntentResponseParameterObjectType ?? types[p.INIntentResponseParameterType] ?? 'NSObject';
  const codes = ['unspecified', 'ready', 'continueInApp', 'inProgress', 'success', 'failure', 'failureRequiringAppLaunch'], own = (r.INIntentResponseCodes ?? []).map((c) => c.INIntentResponseCodeName).filter((c) => c && !codes.includes(c));
  let out = `\npublic enum ${response}Code: Int, Sendable {\n${codes.map((c, i) => `    case ${c} = ${i}`).join('\n')}\n${own.map((c, i) => `    case ${named(c)} = ${100 + i}\n`).join('')}}\n`;
  const parameters = new Map((r.INIntentResponseParameters ?? []).map((p) => [p.INIntentResponseParameterName, p]));
  out += `\npublic class ${response}: INIntentResponse, @unchecked Sendable {\n    public internal(set) var code = ${response}Code.unspecified\n`;
  for (const [name, p] of parameters) out += `    public var ${named(name)}: ${p.INIntentResponseParameterSupportsMultipleValues ? `[${kind(p)}]` : kind(p)}?\n`;
  out += `    public convenience init(code: ${response}Code, userActivity: NSUserActivity?) { self.init(); self.code = code; self.userActivity = userActivity }\n`;
  // A code whose words name parameters is made with them.
  for (const c of r.INIntentResponseCodes ?? []) {
    const told = [...new Set([...`${c.INIntentResponseCodeFormatString ?? ''}${c.INIntentResponseCodeConciseFormatString ?? ''}`.matchAll(/\$\{(\w+)\}/g)].map((m) => m[1]))].filter((x) => parameters.has(x)); if (!told.length) continue;
    const type = (x) => (parameters.get(x).INIntentResponseParameterSupportsMultipleValues ? `[${kind(parameters.get(x))}]` : kind(parameters.get(x)));
    out += `    public static func ${named(c.INIntentResponseCodeName)}(${told.map((x) => `${x}: ${type(x)}`).join(', ')}) -> ${response} { let made = ${response}(code: .${c.INIntentResponseCodeName}, userActivity: nil); ${told.map((x) => `made.${named(x)} = ${named(x)}`).join('; ')}; return made }\n`;
  }
  out += '}\n';
  const asks = [['handle(intent: I', `completion: @escaping (${response}) -> Void`, response, `${response}()`], ['confirm(intent: I', `completion: @escaping (${response}) -> Void`, response, `${response}(code: .ready, userActivity: nil)`]];
  for (const p of n.INIntentParameters ?? []) {
    const name = p.INIntentParameterName, title = name[0].toUpperCase() + name.slice(1), custom = p.INIntentParameterEnumType ?? p.INIntentParameterObjectType, many = p.INIntentParameterSupportsMultipleValues;
    let result = custom ? `${custom}ResolutionResult` : results[p.INIntentParameterType];
    const reasons = [...new Set((p.INIntentParameterUnsupportedReasons ?? []).filter((x) => x.INIntentParameterUnsupportedReasonCustom !== false && /^[a-z]\w*$/i.test(x.INIntentParameterUnsupportedReasonCode ?? '')).map((x) => x.INIntentParameterUnsupportedReasonCode))];
    if (result && reasons.length) {
      const mine = `${base}${title}ResolutionResult`, why = `${base}${title}UnsupportedReason`;
      out += `\npublic enum ${why}: Int, Sendable {\n${reasons.map((x, i) => `    case ${named(x)} = ${i + 1}`).join('\n')}\n}\n`;
      out += `\npublic class ${mine}: ${result}, @unchecked Sendable {\n${custom ? given(mine, custom, !p.INIntentParameterEnumType, 'override ').replaceAll('open ', 'public ') : ''}    public class func unsupported(forReason reason: ${why}) -> ${mine} { ${mine}() }\n}\n`;
      result = mine;
    }
    if (result) { const type = many ? `[${result}]` : result; asks.push([`resolve${title}(for intent: I`, `with completion: @escaping (${type}) -> Void`, type, many ? '[]' : `${result}()`]); }
    if (p.INIntentParameterSupportsDynamicEnumeration && !p.INIntentParameterEnumType) {
      const type = custom ?? ({ String: 'NSString', URL: 'NSURL' }[p.INIntentParameterType] ?? types[p.INIntentParameterType] ?? 'NSObject'), list = `INObjectCollection<${type}>`;
      for (const search of ['', ', searchTerm: String?']) asks.push([`provide${title}OptionsCollection(for intent: I${search}`, `with completion: @escaping (${list}?, Error?) -> Void`, `throws ${list}`, `${list}(items: [])`, 'nil, nil']);
      asks.push([`provide${title}Options(for intent: I`, `with completion: @escaping ([${custom ?? types[p.INIntentParameterType] ?? 'NSObject'}]?, Error?) -> Void`, null, null, 'nil, nil'], [`default${title}(for intent: I`, null, custom ?? types[p.INIntentParameterType], 'nil']);
    }
  }
  const lines = asks.flatMap(([head, completion, type, value, told]) => { const h = head.replace(': I', `: ${intent}`); return [
    ...(completion ? [[`func ${h}, ${completion})`, `completion(${told ?? value})`]] : []),
    ...(completion && type ? [[`func ${h}) async ${type.startsWith('throws ') ? 'throws ' : ''}-> ${type.replace('throws ', '')}`, value]] : []), ...(completion ? [] : [[`func ${h}) -> ${type}?`, value]])]; });
  out += `\npublic protocol ${intent}Handling: NSObjectProtocol {\n${lines.map(([l]) => `    ${l}`).join('\n')}\n}\nextension ${intent}Handling {\n${lines.map(([l, v]) => `    public ${l} { ${v} }`).join('\n')}\n}\n`;
  return out;
}

/** The Swift Xcode writes for the definition at `file`. */
export function intentClasses(file) {
  const d = plist(readFileSync(file, 'utf8').replace(/^[\s\S]*?<plist[^>]*>/, ''));
  let out = 'import Foundation\nimport Intents\n';
  for (const e of d.INEnums ?? []) out += `\npublic enum ${e.INEnumName}: Int, Sendable {\n${e.INEnumValues.map((v) => `    case ${named(v.INEnumValueName)} = ${v.INEnumValueIndex ?? 0}`).join('\n')}\n}\n`;
  const property = (name, type, many) => `    public var ${named(name)}: ${many ? `[${type}]` : type}?`;
  for (const t of d.INTypes ?? []) out += `\npublic class ${t.INTypeName}: INObject, @unchecked Sendable {\n${(t.INTypeProperties ?? []).filter((p) => !p.INTypePropertyDefault).map((p) => property(p.INTypePropertyName, p.INTypePropertyObjectType ?? types[p.INTypePropertyType] ?? 'NSObject', p.INTypePropertySupportsMultipleValues)).join('\n')}\n}\n`;
  // What a parameter of one of those types is resolved to.
  for (const e of d.INEnums ?? []) out += `\nopen class ${e.INEnumName}ResolutionResult: INEnumResolutionResult, @unchecked Sendable {\n${given(`${e.INEnumName}ResolutionResult`, e.INEnumName, false)}}\n`;
  for (const t of d.INTypes ?? []) out += `\nopen class ${t.INTypeName}ResolutionResult: INObjectResolutionResult, @unchecked Sendable {\n${given(`${t.INTypeName}ResolutionResult`, t.INTypeName, true)}}\n`;
  for (const n of d.INIntents ?? []) {
    out += handling(n);
    out += `\npublic class ${n.INIntentClassPrefix ?? ''}${n.INIntentClassName ?? `${n.INIntentName}Intent`}: INIntent, @unchecked Sendable {\n`;
    for (const p of n.INIntentParameters ?? []) {
      const first = p.INIntentParameterMetadata?.INIntentParameterMetadataDefaultValue;
      // An enumeration is never nil: its default, else its unknown.
      out += p.INIntentParameterEnumType && !p.INIntentParameterSupportsMultipleValues
        ? `    public var ${named(p.INIntentParameterName)}: ${p.INIntentParameterEnumType} = .${first ?? 'unknown'}\n`
        : `${property(p.INIntentParameterName, p.INIntentParameterEnumType ?? p.INIntentParameterObjectType ?? types[p.INIntentParameterType] ?? 'NSObject', p.INIntentParameterSupportsMultipleValues)}\n`;
    }
    out += '}\n';
  }
  return out;
}
