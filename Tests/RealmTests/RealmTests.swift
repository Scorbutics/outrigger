import Foundation
import RealmSwift
import Testing

// Realm's stand-in, by what Realm's documentation says of the calls apps make.

private enum Mood: String, PersistableEnum { case calm, busy }
private final class Dog: Object {
    @Persisted(primaryKey: true) var id: Int
    @Persisted var name = "Rex"
    @Persisted var age: Int
    @Persisted var note: String?
    @Persisted var mood: Mood
    @Persisted(originProperty: "dogs") var owners: LinkingObjects<Person>
    convenience init(_ id: Int, _ name: String, age: Int = 1) { self.init(); self.id = id; self.name = name; self.age = age }
}
private final class Person: Object {
    @Persisted var name: String
    @Persisted var dogs: List<Dog>
}
private final class Old: Object {
    var id = "", rank = 0
    override class func primaryKey() -> String? { "id" }
}
private func fresh(_ name: String = #function) throws -> Realm { try Realm(configuration: .init(inMemoryIdentifier: name)) }

@Suite(.serialized) struct RealmTests {
    @Test func whatIsWrittenIsReadBackFilteredAndSorted() throws {
        let realm = try fresh()
        try realm.write { realm.add([Dog(1, "Ada", age: 5), Dog(2, "Bo", age: 2), Dog(3, "Cy", age: 9)]) }
        let dogs = realm.objects(Dog.self)
        #expect(dogs.count == 3)
        #expect(dogs.filter("age > %@ AND name != 'Cy'", 3).map(\.name) == ["Ada"])
        #expect(dogs.where { $0.age >= 2 && $0.name.contains("O", options: .caseInsensitive) }.map(\.id) == [2])
        #expect(dogs.sorted(byKeyPath: "age", ascending: false).map(\.id) == [3, 1, 2])
        #expect(realm.object(ofType: Dog.self, forPrimaryKey: 2)?.name == "Bo")
        #expect(dogs.max(ofProperty: "age") == 9 && dogs.sum(ofProperty: "age") == 16)
        #expect(try Realm(configuration: .init(inMemoryIdentifier: #function)).objects(Dog.self).count == 3)
    }

    @Test func aResultIsLiveAndADeletedObjectIsGone() throws {
        let realm = try fresh(), dogs = realm.objects(Dog.self), dog = Dog(1, "Ada")
        #expect(dogs.isEmpty)
        try realm.write { realm.add(dog) }
        #expect(dogs.count == 1 && dog.realm != nil)
        try realm.write { realm.delete(dog) }
        #expect(dogs.isEmpty && dog.isInvalidated)
    }

    @Test func aWriteThatThrowsAddsNothing() throws {
        let realm = try fresh()
        #expect(throws: CancellationError.self) { try realm.write { realm.add(Dog(1, "Ada")); throw CancellationError() } }
        #expect(realm.objects(Dog.self).isEmpty && !realm.isInWriteTransaction)
    }

    @Test func theSameKeyUpdatesTheObjectThatIsThere() throws {
        let realm = try fresh(), dog = Dog(1, "Ada")
        try realm.write { realm.add(dog); realm.add(Dog(1, "Eve", age: 4), update: .modified) }
        #expect(realm.objects(Dog.self).count == 1 && dog.name == "Eve" && dog.age == 4)
        let old = Old(); old.id = "a"; old.rank = 1; let newer = Old(); newer.id = "a"; newer.rank = 2
        try realm.write { realm.add(old); realm.add(newer, update: .all) }
        #expect(realm.objects(Old.self).map(\.rank) == [2])
        try realm.write { realm.create(Dog.self, value: ["id": 1, "name": "Ida"], update: .modified) }
        #expect(dog.name == "Ida")
    }

    @Test func aListsObjectsAreStoredWithItsOwnerAndKnowIt() throws {
        let realm = try fresh(), person = Person(), dog = Dog(1, "Ada")
        person.name = "Kim"; person.dogs.append(dog)
        try realm.write { realm.add(person) }
        #expect(realm.objects(Dog.self).count == 1)
        #expect(dog.owners.first?.name == "Kim")
        #expect(realm.objects(Person.self).filter("ANY dogs.name == 'Ada'").count == 1)
        try realm.write { person.dogs.append(Dog(2, "Bo")) }
        #expect(realm.objects(Dog.self).count == 2)
        try realm.write { realm.delete(dog) }
        #expect(person.dogs.map(\.id) == [2])
    }

    @Test func aPropertyNeverSetIsItsTypesEmptyValue() {
        let dog = Dog()
        #expect(dog.age == 0 && dog.note == nil && dog.name == "Rex" && dog.mood == .calm)
        #expect(Dog(value: ["id": 7, "name": "Io"]).id == 7)
    }

    @MainActor @Test func anObserverIsToldWhatChanged() async throws {
        let realm = try fresh(); var told: [String] = []
        try realm.write { realm.add([Dog(1, "Ada"), Dog(2, "Bo")]) }
        let token = realm.objects(Dog.self).observe { change in
            switch change {
            case .initial(let all): told.append("initial \(all.count)")
            case .update(_, let gone, let came, let changed): told.append("\(gone) \(came) \(changed)")
            case .error: told.append("error")
            }
        }
        for _ in 0..<100 where told.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        try realm.write { realm.object(ofType: Dog.self, forPrimaryKey: 2)?.name = "Bea"; realm.add(Dog(3, "Cy")) }
        for _ in 0..<100 where told.count < 2 { try await Task.sleep(for: .milliseconds(5)) }
        token.invalidate()
        try realm.write { realm.deleteAll() }
        try await Task.sleep(for: .milliseconds(30))
        #expect(told == ["initial 2", "[] [2] [1]"])
    }
}
