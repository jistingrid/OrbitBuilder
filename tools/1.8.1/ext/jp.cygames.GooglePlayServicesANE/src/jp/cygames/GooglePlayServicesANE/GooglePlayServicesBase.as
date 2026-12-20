package jp.cygames.GooglePlayServicesANE
{
	import flash.external.ExtensionContext;

	public class GooglePlayServicesBase
	{
		private var context:ExtensionContext;

		public function GooglePlayServicesBase()
		{
			context = ExtensionContext.createExtensionContext("jp.cygames.GooglePlayServicesANE", "");
		}

		public function dispose() : void
		{
			if (context) context.dispose();
			context = null;
		}
	}
}
