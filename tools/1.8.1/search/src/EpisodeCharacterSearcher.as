package pinball.common.data.character.repository
{
   import flash.Boot;
   import haxe.ds.Option;
   import pinball.common.data.character.GeneralCharacterLogic;
   import pinball.common.tools.StringExtended;
   import pinball.error.ClientError;
   
   public class EpisodeCharacterSearcher
   {
      
      public var keywordSearchText:Option;
      
      public var filterRarities:Array;
      
      public var filterElements:Array;
      
      public function EpisodeCharacterSearcher(param1:Array = undefined, param2:Option = undefined)
      {
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         var _loc6_:int = 0;
         var _loc7_:int = 0;
         var _loc8_:int = 0;
         if(Boot.skip_constructor)
         {
            return;
         }
         keywordSearchText = param2;
         filterElements = [];
         filterRarities = [];
         var _loc3_:int = 0;
         while(_loc3_ < int(param1.length))
         {
            _loc4_ = int(param1[_loc3_]);
            _loc3_++;
            _loc5_ = _loc4_ & -16777216;
            _loc6_ = _loc5_;
            if(_loc6_ == 0)
            {
               _loc7_ = _loc4_ & 0xFFFFFF;
               if(_loc7_ < 1 || _loc7_ > 5)
               {
                  Boot.lastError = new Error();
                  throw new ClientError(2352,"レアリティとして有効な数値は" + 1 + "から" + 5 + "までです");
               }
               _loc8_ = _loc7_;
               filterRarities.push(_loc8_);
            }
            else if(_loc6_ == 16777216)
            {
               _loc7_ = _loc4_ & 0xFFFFFF;
               _loc8_ = _loc7_;
               filterElements.push(_loc8_);
            }
            else if(_loc6_ != 33554432)
            {
               if(_loc6_ != 50331648)
               {
                  if(_loc6_ != 67108864)
                  {
                     if(_loc6_ != 83886080)
                     {
                        continue;
                     }
                  }
               }
            }
         }
      }
      
      public function matchKeyword(param1:String, param2:GeneralCharacterLogic) : Boolean
      {
         param1 = StringExtended.removeSpace(param1).toLowerCase();
         if(param1 == "")
         {
            return false;
         }
         if(StringExtended.removeSpace(param2.get_name()).toLowerCase().indexOf(param1) >= 0)
         {
            return true;
         }
         if(StringExtended.removeSpace(param2.get_furigana()).toLowerCase().indexOf(param1) >= 0 || StringExtended.removeSpace(param2.get_furigana()).toLowerCase().indexOf(StringExtended.hiraganaToKatakana(param1)) >= 0)
         {
            return true;
         }
         return false;
      }
      
      public function match(param1:GeneralCharacterLogic) : Boolean
      {
         if(int(filterElements.length) != 0 && filterElements.indexOf(param1.get_element()) == -1)
         {
            return false;
         }
         if(int(filterRarities.length) != 0 && filterRarities.indexOf(param1.get_rarity()) == -1)
         {
            return false;
         }
         var _loc2_:Option = keywordSearchText;
         switch(_loc2_.index)
         {
            case 0:
               if(!matchKeyword(_loc2_.params[0],param1))
               {
                  return false;
               }
               break;
            default:
            case 1:
         }
         return true;
      }
   }
}

