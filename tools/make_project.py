#!/usr/bin/env python3
"""Writes ScrewWordQuest.xcodeproj (Xcode 16+ format with file-system synchronized groups,
so every file inside ScrewWordQuest/ and ScrewWordQuestTests/ is picked up automatically)."""
import hashlib, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def oid(name): return hashlib.md5(name.encode()).hexdigest()[:24].upper()
I = {k: oid(k) for k in """project maingroup products appgroup testgroup appproduct testproduct apptarget testtarget
appsources appframeworks appresources testsources testframeworks testresources proxy dep
projdebug projrelease appdebug apprelease testdebug testrelease projlist applist testlist""".split()}

common = """				ALWAYS_SEARCH_USER_PATHS = NO;
				ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
				CLANG_ANALYZER_NONNULL = YES;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
				CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
				COPY_PHASE_STRIP = NO;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_USER_SCRIPT_SANDBOXING = YES;
				GCC_C_LANGUAGE_STANDARD = gnu17;
				GCC_WARN_UNUSED_VARIABLE = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
				MTL_FAST_MATH = YES;
				SDKROOT = iphoneos;
				SWIFT_VERSION = 6.0;
"""
proj_debug = common + """				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_TESTABILITY = YES;
				GCC_OPTIMIZATION_LEVEL = 0;
				GCC_PREPROCESSOR_DEFINITIONS = ("DEBUG=1", "$(inherited)");
				ONLY_ACTIVE_ARCH = YES;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
"""
proj_release = common + """				DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
				ENABLE_NS_ASSERTIONS = NO;
				SWIFT_COMPILATION_MODE = wholemodule;
				VALIDATE_PRODUCT = YES;
"""
app = """				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = YES;
				INFOPLIST_FILE = Config/Info.plist;
				INFOPLIST_KEY_CFBundleDisplayName = "Screw Word Quest";
				INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.word-games";
				INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
				INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
				INFOPLIST_KEY_UIRequiresFullScreen = YES;
				INFOPLIST_KEY_UIStatusBarStyle = UIStatusBarStyleLightContent;
				INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown";
				INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = UIInterfaceOrientationPortrait;
				LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks");
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.qurat.screwwordquest;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SUPPORTS_MACCATALYST = NO;
				SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;
				SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_STRICT_CONCURRENCY = complete;
				TARGETED_DEVICE_FAMILY = "1,2";
"""
test = """				BUNDLE_LOADER = "$(TEST_HOST)";
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = YES;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.qurat.screwwordquest.tests;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SWIFT_EMIT_LOC_STRINGS = NO;
				TARGETED_DEVICE_FAMILY = "1,2";
				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/ScrewWordQuest.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/ScrewWordQuest";
"""
def cfg(key, name, settings):
    return f"""		{I[key]} /* {name} */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
{settings}			}};
			name = {name};
		}};
"""
def phase(key, isa):
    return f"""		{I[key]} = {{
			isa = {isa};
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
"""
def clist(key, a, b):
    return f"""		{I[key]} = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{I[a]} /* Debug */,
				{I[b]} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
"""
out = f"""// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 77;
	objects = {{

/* Begin PBXContainerItemProxy section */
		{I['proxy']} = {{
			isa = PBXContainerItemProxy;
			containerPortal = {I['project']};
			proxyType = 1;
			remoteGlobalIDString = {I['apptarget']};
			remoteInfo = ScrewWordQuest;
		}};
/* End PBXContainerItemProxy section */

/* Begin PBXFileReference section */
		{I['appproduct']} /* ScrewWordQuest.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = ScrewWordQuest.app; sourceTree = BUILT_PRODUCTS_DIR; }};
		{I['testproduct']} /* ScrewWordQuestTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = ScrewWordQuestTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};
/* End PBXFileReference section */

/* Begin PBXFileSystemSynchronizedRootGroup section */
		{I['appgroup']} /* ScrewWordQuest */ = {{
			isa = PBXFileSystemSynchronizedRootGroup;
			path = ScrewWordQuest;
			sourceTree = "<group>";
		}};
		{I['testgroup']} /* ScrewWordQuestTests */ = {{
			isa = PBXFileSystemSynchronizedRootGroup;
			path = ScrewWordQuestTests;
			sourceTree = "<group>";
		}};
/* End PBXFileSystemSynchronizedRootGroup section */

/* Begin PBXFrameworksBuildPhase section */
{phase('appframeworks', 'PBXFrameworksBuildPhase')}{phase('testframeworks', 'PBXFrameworksBuildPhase')}/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		{I['maingroup']} = {{
			isa = PBXGroup;
			children = (
				{I['appgroup']} /* ScrewWordQuest */,
				{I['testgroup']} /* ScrewWordQuestTests */,
				{I['products']} /* Products */,
			);
			sourceTree = "<group>";
		}};
		{I['products']} /* Products */ = {{
			isa = PBXGroup;
			children = (
				{I['appproduct']} /* ScrewWordQuest.app */,
				{I['testproduct']} /* ScrewWordQuestTests.xctest */,
			);
			name = Products;
			sourceTree = "<group>";
		}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		{I['apptarget']} /* ScrewWordQuest */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {I['applist']};
			buildPhases = (
				{I['appsources']},
				{I['appframeworks']},
				{I['appresources']},
			);
			buildRules = (
			);
			dependencies = (
			);
			fileSystemSynchronizedGroups = (
				{I['appgroup']} /* ScrewWordQuest */,
			);
			name = ScrewWordQuest;
			packageProductDependencies = (
			);
			productName = ScrewWordQuest;
			productReference = {I['appproduct']} /* ScrewWordQuest.app */;
			productType = "com.apple.product-type.application";
		}};
		{I['testtarget']} /* ScrewWordQuestTests */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {I['testlist']};
			buildPhases = (
				{I['testsources']},
				{I['testframeworks']},
				{I['testresources']},
			);
			buildRules = (
			);
			dependencies = (
				{I['dep']},
			);
			fileSystemSynchronizedGroups = (
				{I['testgroup']} /* ScrewWordQuestTests */,
			);
			name = ScrewWordQuestTests;
			packageProductDependencies = (
			);
			productName = ScrewWordQuestTests;
			productReference = {I['testproduct']} /* ScrewWordQuestTests.xctest */;
			productType = "com.apple.product-type.bundle.unit-test";
		}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		{I['project']} /* Project object */ = {{
			isa = PBXProject;
			attributes = {{
				BuildIndependentTargetsInParallel = 1;
				LastSwiftUpdateCheck = 1600;
				LastUpgradeCheck = 1600;
				TargetAttributes = {{
					{I['apptarget']} = {{
						CreatedOnToolsVersion = 16.0;
					}};
					{I['testtarget']} = {{
						CreatedOnToolsVersion = 16.0;
						TestTargetID = {I['apptarget']};
					}};
				}};
			}};
			buildConfigurationList = {I['projlist']};
			developmentRegion = en;
			hasScannedForEncodings = 0;
			knownRegions = (
				en,
				Base,
			);
			mainGroup = {I['maingroup']};
			minimizedProjectReferenceProxies = 1;
			preferredProjectObjectVersion = 77;
			productRefGroup = {I['products']} /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				{I['apptarget']} /* ScrewWordQuest */,
				{I['testtarget']} /* ScrewWordQuestTests */,
			);
		}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
{phase('appresources', 'PBXResourcesBuildPhase')}{phase('testresources', 'PBXResourcesBuildPhase')}/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
{phase('appsources', 'PBXSourcesBuildPhase')}{phase('testsources', 'PBXSourcesBuildPhase')}/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
		{I['dep']} = {{
			isa = PBXTargetDependency;
			target = {I['apptarget']} /* ScrewWordQuest */;
			targetProxy = {I['proxy']};
		}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
{cfg('projdebug', 'Debug', proj_debug)}{cfg('projrelease', 'Release', proj_release)}{cfg('appdebug', 'Debug', app)}{cfg('apprelease', 'Release', app)}{cfg('testdebug', 'Debug', test)}{cfg('testrelease', 'Release', test)}/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
{clist('projlist', 'projdebug', 'projrelease')}{clist('applist', 'appdebug', 'apprelease')}{clist('testlist', 'testdebug', 'testrelease')}/* End XCConfigurationList section */
	}};
	rootObject = {I['project']} /* Project object */;
}}
"""
d = os.path.join(ROOT, "ScrewWordQuest.xcodeproj")
os.makedirs(os.path.join(d, "xcshareddata", "xcschemes"), exist_ok=True)
open(os.path.join(d, "project.pbxproj"), "w").write(out)
scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1600" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{I['apptarget']}" BuildableName = "ScrewWordQuest.app" BlueprintName = "ScrewWordQuest" ReferencedContainer = "container:ScrewWordQuest.xcodeproj"></BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference skipped = "NO" parallelizable = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{I['testtarget']}" BuildableName = "ScrewWordQuestTests.xctest" BlueprintName = "ScrewWordQuestTests" ReferencedContainer = "container:ScrewWordQuest.xcodeproj"></BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "NO">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{I['apptarget']}" BuildableName = "ScrewWordQuest.app" BlueprintName = "ScrewWordQuest" ReferencedContainer = "container:ScrewWordQuest.xcodeproj"></BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{I['apptarget']}" BuildableName = "ScrewWordQuest.app" BlueprintName = "ScrewWordQuest" ReferencedContainer = "container:ScrewWordQuest.xcodeproj"></BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug"></AnalyzeAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES"></ArchiveAction>
</Scheme>
"""
open(os.path.join(d, "xcshareddata", "xcschemes", "ScrewWordQuest.xcscheme"), "w").write(scheme)
print("project written")
