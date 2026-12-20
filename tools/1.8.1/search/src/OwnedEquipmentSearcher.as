package pinball.common.data.item.repository
{
   import flash.Boot;
   import haxe.ds.Option;
   import pinball.common.data.ability.EquipmentAbilityLogic;
   import pinball.common.data.ability.description.AbilityDescriptionSearchTools;
   import pinball.common.data.item.OwnedEquipmentLogic;
   import pinball.common.ds.EnumValueSet;
   import pinball.common.ds.ISet;
   import pinball.common.ds._Set.Set_Impl_;
   import pinball.common.tools.StringExtended;
   
   public class OwnedEquipmentSearcher
   {
      
      public var shouldMatchByElement:Boolean;
      
      public var setting:Object;
      
      public var keywordSearchKinds:Array;
      
      public var filterElementSet:ISet;
      
      public function OwnedEquipmentSearcher(param1:Object = undefined)
      {
         if(Boot.skip_constructor)
         {
            return;
         }
         setting = param1;
         var _loc2_:Option = param1.keywordSearchText;
         keywordSearchKinds = _loc2_.index == 0 && int(param1.keywordSearchKinds.length) == 0 ? [0,1] : param1.keywordSearchKinds;
         filterElementSet = new EnumValueSet();
         Set_Impl_.fromArray(filterElementSet,param1.elements);
         shouldMatchByElement = int(param1.elements.length) > 0;
      }
      
      public function matchKeyword(param1:String, param2:OwnedEquipmentLogic) : Boolean
      {
         var _loc5_:int = 0;
         var _loc6_:* = null as EquipmentAbilityLogic;
         var _loc7_:* = null as String;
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
                  _loc6_ = param2.getAbility(param2.get_level(),param2.get_enhancementLevel());
                  _loc7_ = StringExtended.removeSpace(AbilityDescriptionSearchTools.normalize(_loc6_.getDescriptionWithSimplify(false,false)));
                  if(_loc7_.toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
            }
         }
         return false;
      }
      
      public function match(param1:OwnedEquipmentLogic) : Boolean
      {
         var _loc2_:* = null as Array;
         var _loc3_:* = null as Function;
         var _loc4_:Boolean = false;
         var _loc5_:int = 0;
         var _loc6_:* = null as Option;
         if(shouldMatchByElement)
         {
            _loc2_ = param1.getElements(param1.get_level(),param1.get_enhancementLevel());
            _loc3_ = filterElementSet.contains;
            _loc4_ = false;
            _loc5_ = 0;
            while(_loc5_ < int(_loc2_.length))
            {
               _loc6_ = _loc2_[_loc5_];
               _loc5_++;
               if(Boolean(_loc3_(_loc6_)))
               {
                  _loc4_ = true;
                  break;
               }
            }
            if(!_loc4_)
            {
               return false;
            }
         }
         _loc6_ = setting.keywordSearchText;
         switch(_loc6_.index)
         {
            case 0:
               if(!matchKeyword(_loc6_.params[0],param1))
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

