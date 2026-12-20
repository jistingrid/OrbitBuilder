package pinball.ane.googleId
{
	import flash.external.ExtensionContext;

	public class GoogleIdExtension
	{
		public static function create() : ExtensionContext
		{
			return ExtensionContext.createExtensionContext("pinball.ane.googleId", "");
		}
	}
}
