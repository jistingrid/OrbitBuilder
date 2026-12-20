package com.gibits.leitingaar.events
{
	import flash.events.Event;

	public class CallBack extends Event
	{
		public static const LOGINCALLBACK:String = "LOGINCALLBACK";
		public static const PAYCALLBACK:String = "PAYCALLBACK";
		public static const PAYWALLCALLBACK:String = "PAYWALLCALLBACK";
		public static const LOGOUTCALLBACK:String = "LOGOUTCALLBACK";
		public static const QUITCALLBACK:String = "QUITCALLBACK";
		public static const EXCHANGECALLBACK:String = "EXCHANGECALLBACK";
		public static const UNLOCKCALLBACK:String = "UNLOCKCALLBACK";
		public static const INITCALLBACK:String = "INITCALLBACK";
		public static const DEVICETOKENCALLBACK:String = "TOKEN_SUCCESS";
		public static const RECEIVECLIENTIDBACK:String = "RECEIVECLIENTID";
		public static const AGREEPRIVACYCALLBACK:String = "AGREEPRIVACY";
		public static const MONITORINGNETWORKCALLBACK:String = "monitoringNetwork";
		public static const MICROCOMMUNITYCALLBACK:String = "microCommunityCallback";
		public static const WORDFILTERCALLBACK:String = "wordFilterCallback";

		public var callBackString:String = null;
		public var loginStatus:String = null;

		public function CallBack(type:String)
		{
			super(type);
		}

		override public function clone() : Event
		{
			var copy:CallBack = new CallBack(type);
			copy.callBackString = callBackString;
			copy.loginStatus = loginStatus;
			return copy;
		}
	}
}
