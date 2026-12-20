package com.gbitstools.ane.extension
{
	import flash.events.EventDispatcher;
	import flash.events.StatusEvent;
	import flash.external.ExtensionContext;

	public class GbitsToolsExtension extends EventDispatcher
	{
		private static const READFILE:String = "GBITSTOOLS_READFILE";
		private static var instance:GbitsToolsExtension;

		private var context:ExtensionContext;

		public function GbitsToolsExtension()
		{
			context = ExtensionContext.createExtensionContext("com.gbitstools", "");
			if (!context) throw new Error("com.gbitstools is not available");
			context.addEventListener(StatusEvent.STATUS, onStatus);
		}

		public static function getInstance() : GbitsToolsExtension
		{
			if (!instance) instance = new GbitsToolsExtension();
			return instance;
		}

		public function init(threadCount:String, isDebug:String) : void { context.call("init", threadCount, isDebug); }
		public function destroy() : void { context.call("destroy"); }
		public function readfile(path:String, isAsync:String) : void { context.call("readfile", path, isAsync); }
		public function setLocalStorePath(path:String) : void { context.call("setlocalstore", path); }

		private function onStatus(event:StatusEvent) : void
		{
			if (event.code == READFILE)
				dispatchEvent(new StatusEvent(READFILE, false, false, READFILE, event.level));
		}
	}
}
