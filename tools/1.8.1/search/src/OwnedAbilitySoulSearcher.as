package pinball.common.data.item.repository
{
   import flash.Boot;
   import haxe.ds.Option;
   import pinball.common.data.ability.AbilitySoulAbilityLogic;
   import pinball.common.data.ability.description.AbilityDescriptionSearchTools;
   import pinball.common.data.item.OwnedAbilitySoulLogic;
   import pinball.common.tools.StringExtended;
   
   public class OwnedAbilitySoulSearcher
   {
      
      public var keywordSearchKinds:Array;
      
      public var filterSetting:Object;
      
      public function OwnedAbilitySoulSearcher(param1:Object = undefined)
      {
         if(Boot.skip_constructor)
         {
            return;
         }
         filterSetting = param1;
         var _loc2_:Option = param1.keywordSearchText;
         keywordSearchKinds = _loc2_.index == 0 && int(param1.keywordSearchKinds.length) == 0 ? [0,1] : param1.keywordSearchKinds;
      }
      
      public function matchUseStatus(param1:OwnedAbilitySoulLogic) : Boolean
      {
         if(int(filterSetting.useStatuses.length) == 0)
         {
            return true;
         }
         var _loc2_:Option = param1.getCharacterId();
         if(_loc2_.index == 0)
         {
            return filterSetting.useStatuses.indexOf(1) != -1;
         }
         return filterSetting.useStatuses.indexOf(0) != -1;
      }
      
      public function matchKeyword(param1:String, param2:OwnedAbilitySoulLogic) : Boolean
      {
         var _loc5_:int = 0;
         var _loc6_:* = null as String;
         param1 = StringExtended.removeSpace(param1).toLowerCase();
         if(param1 == "")
         {
            return false;
         }
         var _loc3_:int = 0;
         var _loc4_:Array = keywordSearchKinds;
         while(_loc3_ < int(_loc4_.length))
         {
            _loc5_ = int(_loc4_[_loc3_]);
            _loc3_++;
            switch(_loc5_)
            {
               case 0:
                  if(StringExtended.removeSpace(param2.get_name()).toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
                  break;
               case 1:
                  _loc6_ = StringExtended.removeSpace(AbilityDescriptionSearchTools.normalize(param2.getAbility().getDescriptionWithSimplify(false,false)));
                  if(_loc6_.toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
            }
         }
         return false;
      }
      
      public function matchElement(param1:OwnedAbilitySoulLogic) : Boolean
      {
         var _loc4_:* = null as Option;
         if(int(filterSetting.elements.length) == 0)
         {
            return true;
         }
         var _loc2_:int = 0;
         var _loc3_:Array = filterSetting.elements;
         while(_loc2_ < int(_loc3_.length))
         {
            _loc4_ = _loc3_[_loc2_];
            _loc2_++;
            switch(_loc4_.index)
            {
               case 0:
                  if(int(param1.get_elements().length) < 6 && param1.get_elements().indexOf(int(_loc4_.params[0])) != -1)
                  {
                     return true;
                  }
                  break;
               case 1:
                  if(int(param1.get_elements().length) == 6)
                  {
                     return true;
                  }
            }
         }
         return false;
      }
      
      public function match(param1:OwnedAbilitySoulLogic) : Boolean
      {
         if(!matchUseStatus(param1))
         {
            return false;
         }
         if(!matchElement(param1))
         {
            return false;
         }
         var _loc2_:Option = filterSetting.keywordSearchText;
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

