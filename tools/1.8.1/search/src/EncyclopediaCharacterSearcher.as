package pinball.scene.encyclopedia.character
{
   import flash.Boot;
   import haxe.ds.Option;
   import pinball.common.data.character.repository._CharacterFilter.CharacterFilter_Impl_;
   import pinball.common.data.general._ElementKind.ElementKind_Impl_;
   import pinball.error.ClientError;
   
   public class EncyclopediaCharacterSearcher
   {
      
      public var statusFilterKind:int;
      
      public var searchCharacterName:Option;
      
      public var filterRarities:Array;
      
      public var filterRaces:Array;
      
      public var filterGenders:Array;
      
      public var filterElements:Array;
      
      public function EncyclopediaCharacterSearcher(param1:Object = undefined)
      {
         if(Boot.skip_constructor)
         {
            return;
         }
         update(param1,0);
      }
      
      public function update(param1:Object, param2:int) : void
      {
         var _loc6_:int = 0;
         var _loc7_:int = 0;
         var _loc8_:int = 0;
         var _loc9_:int = 0;
         var _loc10_:int = 0;
         var _loc11_:* = null as String;
         var _loc3_:String = param1.searchCharacterName;
         searchCharacterName = _loc3_ != null ? Option.Some(_loc3_) : Option.None;
         statusFilterKind = param2;
         filterElements = [];
         filterRarities = [];
         filterRaces = [];
         filterGenders = [];
         var _loc4_:int = 0;
         var _loc5_:Array = param1.filters;
         while(_loc4_ < int(_loc5_.length))
         {
            _loc6_ = int(_loc5_[_loc4_]);
            _loc4_++;
            _loc7_ = _loc6_ & -16777216;
            _loc8_ = _loc7_;
            if(_loc8_ == 0)
            {
               _loc9_ = _loc6_ & 0xFFFFFF;
               if(_loc9_ < 0 || _loc9_ > 5)
               {
                  Boot.lastError = new Error();
                  throw new ClientError(2352,"レアリティとして有効な数値は" + 0 + "から" + 5 + "までです");
               }
               _loc10_ = _loc9_;
               filterRarities.push(_loc10_);
            }
            else if(_loc8_ == 16777216)
            {
               _loc9_ = _loc6_ & 0xFFFFFF;
               _loc10_ = ElementKind_Impl_.toColorlessable(_loc9_);
               filterElements.push(_loc10_);
            }
            else if(_loc8_ == 33554432)
            {
               _loc9_ = _loc6_ & 0xFFFFFF;
               _loc10_ = _loc9_;
               filterGenders.push(_loc10_);
            }
            else if(_loc8_ == 50331648)
            {
               _loc11_ = CharacterFilter_Impl_.RACES[_loc6_ & 0xFFFFFF];
               filterRaces.push(_loc11_);
            }
         }
         if(int(filterRaces.length) != 0)
         {
            filterRaces.sort(Reflect.compare);
         }
      }
      
      public function matchRace(param1:Array, param2:Object) : Boolean
      {
         var _loc5_:* = null as String;
         var _loc3_:Array = param2.races.copy();
         _loc3_.sort(Reflect.compare);
         var _loc4_:int = 0;
         while(_loc4_ < int(param1.length))
         {
            _loc5_ = param1[_loc4_];
            _loc4_++;
            if(_loc3_.indexOf(_loc5_) > -1)
            {
               return true;
            }
         }
         return false;
      }
      
      public function match(param1:Object) : Boolean
      {
         if(statusFilterKind == 2 && !Boolean(param1.unread))
         {
            return false;
         }
         if(statusFilterKind == 1 && !Boolean(param1.isLocked))
         {
            return false;
         }
         if(int(filterElements.length) != 0 && filterElements.indexOf(int(param1.element)) == -1)
         {
            return false;
         }
         if(int(filterRarities.length) != 0 && filterRarities.indexOf(int(param1.rarity)) == -1)
         {
            return false;
         }
         if(int(filterGenders.length) != 0 && filterGenders.indexOf(int(param1.gender)) == -1)
         {
            return false;
         }
         if(int(filterRaces.length) != 0 && !matchRace(filterRaces,param1))
         {
            return false;
         }
         var _loc2_:Option = searchCharacterName;
         switch(_loc2_.index)
         {
            case 0:
               if(param1.name.toLowerCase().indexOf(String(_loc2_.params[0]).toLowerCase()) == -1)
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

