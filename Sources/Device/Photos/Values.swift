// What Photos' interface says in UIKit's names. The library here is empty and keeps nothing.
import AppleAdditions
import AppleStubs
import UIKit

extension PHAssetChangeRequest {
    /// Asked of inside performChanges, which is not run here.
    public class func creationRequestForAsset(from image: UIImage) -> Self { _stubMake() as! Self }
}

// Changes to a library that is empty and keeps nothing, by any collection of what is in it.
extension PHFetchResult: NSFastEnumeration {}
extension PHAssetChangeRequest {
    public class func deleteAssets(_ assets: any NSFastEnumeration) {}
}
extension PHAssetCollectionChangeRequest {
    public class func deleteAssetCollections(_ collections: any NSFastEnumeration) {}
    public func addAssets(_ assets: any NSFastEnumeration) {}
    public func insertAssets(_ assets: any NSFastEnumeration, at indexes: IndexSet) {}
    public func removeAssets(_ assets: any NSFastEnumeration) {}
    public func replaceAssets(at indexes: IndexSet, withAssets assets: any NSFastEnumeration) {}
}
extension PHCollectionListChangeRequest {
    public class func deleteCollectionLists(_ lists: any NSFastEnumeration) {}
    public func addChildCollections(_ collections: any NSFastEnumeration) {}
    public func insertChildCollections(_ collections: any NSFastEnumeration, at indexes: IndexSet) {}
    public func removeChildCollections(_ collections: any NSFastEnumeration) {}
    public func replaceChildCollections(at indexes: IndexSet, withChildCollections collections: any NSFastEnumeration) {}
}
