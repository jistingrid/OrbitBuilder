package com.gibits.leitingaar
{
	import com.gibits.leitingaar.events.CallBack;
	import flash.events.EventDispatcher;
	import flash.events.StatusEvent;
	import flash.external.ExtensionContext;

	public class LeitingSDKExtension extends EventDispatcher
	{
		private static const FORWARDED:Array = [
			CallBack.LOGINCALLBACK, CallBack.PAYCALLBACK, CallBack.PAYWALLCALLBACK, CallBack.LOGOUTCALLBACK,
			CallBack.QUITCALLBACK, CallBack.INITCALLBACK, CallBack.DEVICETOKENCALLBACK, CallBack.RECEIVECLIENTIDBACK,
			CallBack.AGREEPRIVACYCALLBACK, CallBack.MONITORINGNETWORKCALLBACK, CallBack.MICROCOMMUNITYCALLBACK,
			CallBack.WORDFILTERCALLBACK
		];
		private static var instance:LeitingSDKExtension;

		private var context:ExtensionContext;
		private var inited:Boolean = false;

		public function LeitingSDKExtension()
		{
			context = ExtensionContext.createExtensionContext("com.gibits.leitingaar", "");
			if (!context) throw new Error("com.gibits.leitingaar is not available");
			context.addEventListener(StatusEvent.STATUS, onStatus);
		}

		public static function getInstance() : LeitingSDKExtension
		{
			if (!instance) instance = new LeitingSDKExtension();
			return instance;
		}

		public static function resetInstance() : void
		{
			if (instance) instance.dispose();
			instance = new LeitingSDKExtension();
		}

		private function onStatus(event:StatusEvent) : void
		{
			if (FORWARDED.indexOf(event.code) < 0) return;
			if (event.code == CallBack.INITCALLBACK) inited = true;
			var out:CallBack = new CallBack(event.code);
			out.callBackString = event.level;
			dispatchEvent(out);
		}

		public function dispose() : void { context.removeEventListener(StatusEvent.STATUS, onStatus); }
		public function isInited() : Boolean { return inited; }

		public function init(params:String) : void { context.call("init", params); }
		public function initGetui() : void { context.call("initGetui"); }
		public function getuiTurnOnPush() : void { context.call("getuiTurnOnPush"); }
		public function getuiTurnOffPush() : void { context.call("getuiTurnOffPush"); }
		public function registerPush() : void { context.call("registerPush"); }
		public function login() : void { context.call("login"); }
		public function activate() : void { context.call("activate"); }
		public function accountCenter() : void { context.call("accountCenter"); }
		public function logout() : void { context.call("logout"); }
		public function quit() : void { context.call("quit"); }
		public function showPrivacy() : void { context.call("showPrivacy"); }
		public function showLicense() : void { context.call("showLicense"); }
		public function tapWake() : void { context.call("tapWake"); }
		public function tapComment() : void { context.call("tapComment"); }
		public function channelStore() : void { context.call("channelStore"); }
		public function pay(params:String) : void { context.call("pay", params); }
		public function loginReport(params:String) : void { context.call("loginReport", params); }
		public function createRoleReport(params:String) : void { context.call("createRoleReport", params); }
		public function levelUpReport(params:String) : void { context.call("levelUpReport", params); }
		public function showTips(params:String) : void { context.call("showTips", params); }
		public function logD(params:String) : void { context.call("logD", params); }
		public function showMicroCommunity(params:String) : void { context.call("showMicroCommunity", params); }
		public function wordFilter(params:String) : void { context.call("wordFilter", params); }
		public function startActivity(params:String) : void { context.call("startActivity", params); }
		public function helper(roleLevel:String, roleName:String, gameZone:String) : void { context.call("helper", roleLevel, roleName, gameZone); }
		public function helperIos(params:String) : void { context.call("helper", params); }
		public function eventReport(plugName:String, eventKey:String, eventValue:String) : void { context.call("eventReport", plugName, eventKey, eventValue); }
		public function showPrivacyIos() : void { context.call("start", "Privacy", ""); }
		public function showLicenseIos() : void { context.call("start", "License", ""); }
		public function showPrivacyCollection() : void { context.call("start", "PrivacyCollection", ""); }
		public function showThirdpartyCollection() : void { context.call("start", "ThirdpartyCollection", ""); }
		public function showMicroCommunityIos(params:String) : void { context.call("start", "MicroCommunity", params); }
		public function wordFilterIos(params:String) : void { context.call("start", "WordFilter", params); }
		public function getPropertiesValue(params:String) : Object { return context.call("getPropertiesValue", params); }
		public function getDeviceInfo(encode:String) : Object { return context.call("getDeviceInfo", encode); }
		public function getOSVersion(params:String) : Object { return context.call("getOSVersion", params); }
		public function checkPackInfo(params:String) : Boolean { return context.call("checkPackInfo", params); }

		public function showStoreReview(params:String) : void
		{
			if (params.length == 0) context.call("showStoreReview");
			else context.call("openMarketReview", params);
		}
	}
}
