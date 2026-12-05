import XCTest
@testable import XLKanyuHarness
@testable import XLKanyuReference
final class ReferenceParityTests:XCTestCase {
    func testReferenceParity() throws {
        let p=XLParity()
        for period in 1...9 {
            for (i,mountain) in XLKanyuHarness.CompassMath.mountains.enumerated() {
                let face=XLKanyuHarness.CompassMath.mountains[(i+12)%24]
                let sitPalace=XLKanyuHarness.CompassMath.palace(for:Double(i)*15)
                let facePalace=XLKanyuHarness.CompassMath.palace(for:Double((i+12)%24)*15)
                p.compare(XLKanyuHarness.FengshuiEngine.chart(period:period,sitMountain:mountain,sitPalace:sitPalace,faceMountain:face,facePalace:facePalace),XLKanyuReference.FengshuiEngine.chart(period:period,sitMountain:mountain,sitPalace:sitPalace,faceMountain:face,facePalace:facePalace),label:"chart.\(period).\(mountain)")
                p.compare(XLKanyuHarness.FengshuiEngine.starDirection(center:period,refMountain:mountain),XLKanyuReference.FengshuiEngine.starDirection(center:period,refMountain:mountain),label:"flight.\(period).\(mountain)")
            }
        }
        for gua in XLKanyuHarness.CompassMath.palaces {
            p.compare(XLKanyuHarness.FengshuiEngine.youNian(house:gua),XLKanyuReference.FengshuiEngine.youNian(house:gua),label:"youNian.\(gua)")
        }
        for year in 1900...2100 {
            p.compare(XLKanyuHarness.FengshuiEngine.period(forYear:year),XLKanyuReference.FengshuiEngine.period(forYear:year),label:"period.\(year)")
            p.compare(XLKanyuHarness.FengshuiEngine.annualStar(year:year),XLKanyuReference.FengshuiEngine.annualStar(year:year),label:"annual.\(year)")
            for gender in ["男","女"] { p.compare(XLKanyuHarness.FengshuiEngine.mingGua(birthYear:year,gender:gender),XLKanyuReference.FengshuiEngine.mingGua(birthYear:year,gender:gender),label:"mingGua.\(year).\(gender)") }
        }
        for angle in stride(from:-15.0,through:375.0,by:7.5) {
            p.compare(XLKanyuHarness.CompassMath.mountain(for:angle),XLKanyuReference.CompassMath.mountain(for:angle),label:"mountain.\(angle)")
            p.compare(XLKanyuHarness.CompassMath.palace(for:angle),XLKanyuReference.CompassMath.palace(for:angle),label:"palace.\(angle)")
        }
        for year in [2024.0,2025,2026,2030,2031] { for lat in [-90.0,-45,0,30.654,89,90] { for lon in [-180.0,0,107.77,180] {
            p.compare(XLKanyuHarness.CompassDeclination.magneticField(latitude:lat,longitude:lon,year:year),XLKanyuReference.CompassDeclination.magneticField(latitude:lat,longitude:lon,year:year),label:"WMM.\(year).\(lat).\(lon)")
        } } }
        for mag in [-1.0,0,90,359,360] { for manual:Double? in [nil,-181,-5,0,5,181] { for device in [-1.0,1,180,359] {
            p.compare(XLKanyuHarness.CompassBearingResolver.resolve(manual:manual,magnetic:mag,deviceTrue:device,latitude:30.654,longitude:107.77,year:2026),XLKanyuReference.CompassBearingResolver.resolve(manual:manual,magnetic:mag,deviceTrue:device,latitude:30.654,longitude:107.77,year:2026),label:"bearing.\(mag).\(String(describing:manual)).\(device)")
        } } }
        p.finish()
    }
}
