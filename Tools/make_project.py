"""يولّد Daily.xcodeproj. المجلدات متزامنة (Xcode 16+)، فأي ملف جديد يدخل المشروع تلقائياً
ولا حاجة لتشغيل هذا السكربت إلا عند تغيير الأهداف أو إعدادات البناء."""
import hashlib, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent


def uid(name):
    return hashlib.md5(name.encode()).hexdigest()[:24].upper()


def q(v):
    if isinstance(v, dict):
        return "{" + " ".join(f"{q(k)} = {q(x)};" for k, x in v.items()) + "}"
    if isinstance(v, (list, tuple)):
        return "(" + " ".join(f"{q(x)}," for x in v) + ")"
    v = str(v)
    if v and all(c.isalnum() and c.isascii() or c in "_./" for c in v):
        return v
    return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


objects = {}


def add(key, isa, /, **fields):
    objects[uid(key)] = {"isa": isa, **fields}
    return uid(key)


def configs(owner, settings, base=None):
    ids = []
    for kind in ("Debug", "Release"):
        extra = {"baseConfigurationReference": base} if base else {}
        ids.append(add(f"{owner}-{kind}", "XCBuildConfiguration", name=kind,
                       buildSettings={**settings.get("all", {}), **settings.get(kind, {})}, **extra))
    return add(f"{owner}-configs", "XCConfigurationList", buildConfigurations=ids,
               defaultConfigurationIsVisible=0, defaultConfigurationName="Release")


folders = {n: add(f"folder-{n}", "PBXFileSystemSynchronizedRootGroup", path=n, sourceTree="<group>")
           for n in ("Daily", "Shared", "DailyWidgets", "DailyTests", "DailyUITests")}
xcconfig = add("xcconfig", "PBXFileReference", lastKnownFileType="text.xcconfig", path="Shared.xcconfig",
               sourceTree="<group>")
others = [add(f"f-{p}", "PBXFileReference", lastKnownFileType=t, path=p, sourceTree="<group>") for p, t in (
    ("App-Info.plist", "text.plist.xml"), ("Widgets-Info.plist", "text.plist.xml"),
    ("App.entitlements", "text.plist.entitlements"), ("Widgets.entitlements", "text.plist.entitlements"))]
config_group = add("g-config", "PBXGroup", path="Config", sourceTree="<group>", children=[xcconfig, *others])

target_info = {
    "Daily": ("com.apple.product-type.application", "Daily.app", "wrapper.application"),
    "DailyWidgets": ("com.apple.product-type.app-extension", "DailyWidgets.appex", "wrapper.app-extension"),
    "DailyTests": ("com.apple.product-type.bundle.unit-test", "DailyTests.xctest", "wrapper.cfbundle"),
    "DailyUITests": ("com.apple.product-type.bundle.ui-testing", "DailyUITests.xctest", "wrapper.cfbundle"),
}
products = {n: add(f"product-{n}", "PBXFileReference", explicitFileType=t, includeInIndex=0, path=p,
                   sourceTree="BUILT_PRODUCTS_DIR") for n, (_, p, t) in target_info.items()}
products_group = add("g-products", "PBXGroup", name="Products", sourceTree="<group>", children=list(products.values()))
main_group = add("g-main", "PBXGroup", sourceTree="<group>",
                 children=[*folders.values(), config_group, products_group])

app_common = {
    "CODE_SIGN_STYLE": "Automatic", "GENERATE_INFOPLIST_FILE": "YES", "CURRENT_PROJECT_VERSION": 1,
    "MARKETING_VERSION": "1.0", "SWIFT_EMIT_LOC_STRINGS": "NO", "TARGETED_DEVICE_FAMILY": 1,
}
settings = {
    "Daily": {"all": {
        **app_common,
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
        "CODE_SIGN_ENTITLEMENTS": "Config/App.entitlements", "INFOPLIST_FILE": "Config/App-Info.plist",
        "INFOPLIST_KEY_CFBundleDisplayName": "Daily",
        "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.productivity",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait",
        "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption": "NO",
        "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
        "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_ID)", "PRODUCT_NAME": "Daily"}},
    "DailyWidgets": {"all": {
        **app_common,
        "CODE_SIGN_ENTITLEMENTS": "Config/Widgets.entitlements", "INFOPLIST_FILE": "Config/Widgets-Info.plist",
        "INFOPLIST_KEY_CFBundleDisplayName": "Daily", "SKIP_INSTALL": "YES",
        "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks",
                                    "@executable_path/../../Frameworks"],
        "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_ID).widgets", "PRODUCT_NAME": "DailyWidgets"}},
    "DailyTests": {"all": {
        **app_common, "BUNDLE_LOADER": "$(TEST_HOST)",
        "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_ID).tests", "PRODUCT_NAME": "DailyTests",
        "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Daily.app/Daily"}},
    "DailyUITests": {"all": {
        **app_common, "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_ID).uitests", "PRODUCT_NAME": "DailyUITests",
        "TEST_TARGET_NAME": "Daily"}},
}
membership = {"Daily": ("Daily", "Shared"), "DailyWidgets": ("DailyWidgets", "Shared"),
              "DailyTests": ("DailyTests",), "DailyUITests": ("DailyUITests",)}
depends = {"Daily": ["DailyWidgets"], "DailyTests": ["Daily"], "DailyUITests": ["Daily"]}
project = uid("project")

embed_file = add("embed-file", "PBXBuildFile", fileRef=products["DailyWidgets"],
                 settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]})
embed = add("embed-phase", "PBXCopyFilesBuildPhase", buildActionMask=2147483647, dstPath="", dstSubfolderSpec=13,
            files=[embed_file], name="Embed Foundation Extensions", runOnlyForDeploymentPostprocessing=0)

targets = []
for n, (ptype, _, _) in target_info.items():
    phases = [add(f"{n}-{isa}", isa, buildActionMask=2147483647, files=[], runOnlyForDeploymentPostprocessing=0)
              for isa in ("PBXSourcesBuildPhase", "PBXFrameworksBuildPhase", "PBXResourcesBuildPhase")]
    if n == "Daily":
        phases.append(embed)
    deps = []
    for d in depends.get(n, []):
        proxy = add(f"proxy-{n}-{d}", "PBXContainerItemProxy", containerPortal=project, proxyType=1,
                    remoteGlobalIDString=uid(f"target-{d}"), remoteInfo=d)
        deps.append(add(f"dep-{n}-{d}", "PBXTargetDependency", target=uid(f"target-{d}"), targetProxy=proxy))
    targets.append(add(f"target-{n}", "PBXNativeTarget", name=n, productName=n, productType=ptype,
                       productReference=products[n], buildPhases=phases, buildRules=[], dependencies=deps,
                       fileSystemSynchronizedGroups=[folders[f] for f in membership[n]],
                       buildConfigurationList=configs(n, settings[n])))

project_settings = {
    "all": {"ALWAYS_SEARCH_USER_PATHS": "NO", "CLANG_ENABLE_MODULES": "YES", "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
            "IPHONEOS_DEPLOYMENT_TARGET": "17.0", "SDKROOT": "iphoneos", "SWIFT_VERSION": "5.0",
            "LOCALIZATION_PREFERS_STRING_CATALOGS": "YES", "ENABLE_STRICT_OBJC_MSGSEND": "YES"},
    "Debug": {"DEBUG_INFORMATION_FORMAT": "dwarf", "ENABLE_TESTABILITY": "YES", "ONLY_ACTIVE_ARCH": "YES",
              "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone"},
    "Release": {"DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym", "SWIFT_COMPILATION_MODE": "wholemodule",
                "VALIDATE_PRODUCT": "YES"},
}
attrs = {uid(f"target-{n}"): {"CreatedOnToolsVersion": "16.0",
                              **({"TestTargetID": uid("target-Daily")} if n.endswith("Tests") else {})}
         for n in target_info}
objects[project] = {"isa": "PBXProject",
                    "attributes": {"BuildIndependentTargetsInParallel": 1, "LastSwiftUpdateCheck": 1600,
                                   "LastUpgradeCheck": 1600, "TargetAttributes": attrs},
                    "buildConfigurationList": configs("project", project_settings, base=xcconfig),
                    "developmentRegion": "ar", "hasScannedForEncodings": 0, "knownRegions": ["ar", "Base"],
                    "mainGroup": main_group, "minimizedProjectReferenceProxies": 1, "preferredProjectObjectVersion": 77,
                    "productRefGroup": products_group, "projectDirPath": "", "projectRoot": "", "targets": targets}

lines = ["// !$*UTF8*$!", "{", "\tarchiveVersion = 1;", "\tclasses = {};", "\tobjectVersion = 77;", "\tobjects = {"]
for key, value in sorted(objects.items(), key=lambda kv: (kv[1]["isa"], kv[0])):
    lines.append(f"\t\t{key} = {q(value)};")
lines += ["\t};", f"\trootObject = {project};", "}", ""]
proj = ROOT / "Daily.xcodeproj"
(proj / "xcshareddata/xcschemes").mkdir(parents=True, exist_ok=True)
(proj / "project.pbxproj").write_text("\n".join(lines))


def ref(n):
    return (f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid(f"target-{n}")}" '
            f'BuildableName="{target_info[n][1]}" BlueprintName="{n}" ReferencedContainer="container:Daily.xcodeproj"/>')


tests = "".join(f'<TestableReference skipped="NO">{ref(n)}</TestableReference>' for n in ("DailyTests", "DailyUITests"))
(proj / "xcshareddata/xcschemes/Daily.xcscheme").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
<BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref("Daily")}</BuildActionEntry>
</BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables>{tests}</Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref("Daily")}</BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref("Daily")}</BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
