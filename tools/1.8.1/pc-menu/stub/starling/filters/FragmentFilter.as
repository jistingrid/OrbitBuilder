package starling.filters
{
   import starling.rendering.FilterEffect;
   import starling.rendering.IndexData;
   import starling.rendering.Painter;
   import starling.rendering.VertexData;
   import starling.textures.Texture;

   /** Only what the menu needs to compile; the real class is the game's own. */
   public class FragmentFilter
   {
      public function get numPasses():int { return 1; }
      public function get resolution():Number { return 1; }
      public function set resolution(value:Number):void {}
      public function process(painter:Painter, helper:IFilterHelper, input0:Texture = null, input1:Texture = null, input2:Texture = null, input3:Texture = null):Texture { return null; }
      protected function get effect():FilterEffect { return null; }
      protected function get vertexData():VertexData { return null; }
      protected function get indexData():IndexData { return null; }
   }
}
