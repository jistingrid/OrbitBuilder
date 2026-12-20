package pinball.common.data.character.repository
{
   import flash.Boot;
   import haxe.IMap;
   import haxe.ds.Option;
   import haxe.ds._IntMap.IntMapKeysIterator;
   import pinball.common.data.ability.AbilityLogic;
   import pinball.common.data.ability.LeaderAbilityLogic;
   import pinball.common.data.ability.description.AbilityDescriptionSearchTools;
   import pinball.common.data.character.OwnedCharacterLogic;
   import pinball.common.data.character.repository._CharacterFilter.CharacterFilter_Impl_;
   import pinball.common.data.item.repository.OwnedItemRepository;
   import pinball.common.data.player.PlayerLogic;
   import pinball.common.data.player._PooledExperience.PooledExperience_Impl_;
   import pinball.common.data.skill.action.ActionSkillLogic;
   import pinball.common.tools.StringExtended;
   import pinball.error.ClientError;
   
   public class OwnedCharacterSearcher
   {
      
      public var player:PlayerLogic;
      
      public var keywordSearchText:Option;
      
      public var keywordSearchKinds:Array;
      
      public var filterStances:Array;
      
      public var filterSpecialityTypes:Array;
      
      public var filterReinforceables:Array;
      
      public var filterRarities:Array;
      
      public var filterRaces:Array;
      
      public var filterElements:Array;
      
      public function OwnedCharacterSearcher(param1:Array = undefined, param2:Option = undefined, param3:Array = undefined, param4:PlayerLogic = undefined)
      {
         var _loc6_:int = 0;
         var _loc7_:int = 0;
         var _loc8_:int = 0;
         var _loc9_:int = 0;
         var _loc10_:int = 0;
         var _loc11_:* = null as String;
         var _loc12_:* = null as Array;
         var _loc13_:* = null as ReinforceableButtonKind;
         if(Boot.skip_constructor)
         {
            return;
         }
         player = param4;
         keywordSearchText = param2;
         keywordSearchKinds = param2.index == 0 && int(param3.length) == 0 ? [0,1,2,3] : param3;
         filterElements = [];
         filterRarities = [];
         filterSpecialityTypes = [];
         filterStances = [];
         filterRaces = [];
         filterReinforceables = [];
         var _loc5_:int = 0;
         while(_loc5_ < int(param1.length))
         {
            _loc6_ = int(param1[_loc5_]);
            _loc5_++;
            _loc7_ = _loc6_ & -16777216;
            _loc8_ = _loc7_;
            if(_loc8_ == 0)
            {
               _loc9_ = _loc6_ & 0xFFFFFF;
               if(_loc9_ < 1 || _loc9_ > 5)
               {
                  Boot.lastError = new Error();
                  throw new ClientError(2352,"レアリティとして有効な数値は" + 1 + "から" + 5 + "までです");
               }
               _loc10_ = _loc9_;
               filterRarities.push(_loc10_);
            }
            else if(_loc8_ == 16777216)
            {
               _loc9_ = _loc6_ & 0xFFFFFF;
               _loc10_ = _loc9_;
               filterElements.push(_loc10_);
            }
            else if(_loc8_ == 33554432)
            {
               _loc9_ = _loc6_ & 0xFFFFFF;
               _loc10_ = _loc9_;
               filterSpecialityTypes.push(_loc10_);
            }
            else if(_loc8_ == 50331648)
            {
               _loc11_ = CharacterFilter_Impl_.STANCES[_loc6_ & 0xFFFFFF];
               filterStances.push(_loc11_);
            }
            else if(_loc8_ == 67108864)
            {
               _loc11_ = CharacterFilter_Impl_.RACES[_loc6_ & 0xFFFFFF];
               filterRaces.push(_loc11_);
            }
            else if(_loc8_ == 83886080)
            {
               _loc12_ = null;
               _loc13_ = ReinforceableButtonKind(Type.createEnumIndex(ReinforceableButtonKind,_loc6_ & 0xFFFFFF,_loc12_));
               filterReinforceables.push(_loc13_);
            }
         }
         if(int(filterRaces.length) != 0)
         {
            filterRaces.sort(Reflect.compare);
         }
      }
      
      public function matchReinforceable(param1:OwnedCharacterLogic) : Boolean
      {
         var _loc4_:* = null as ReinforceableButtonKind;
         var _loc5_:* = null as Option;
         var _loc2_:int = 0;
         var _loc3_:Array = filterReinforceables;
         while(_loc2_ < int(_loc3_.length))
         {
            _loc4_ = _loc3_[_loc2_];
            _loc2_++;
            switch(_loc4_.index)
            {
               case 0:
                  if(!param1.isCurrentLevelCap())
                  {
                     _loc5_ = param1.getExperienceToNextLevel();
                     switch(_loc5_.index)
                     {
                        case 0:
                           if(PooledExperience_Impl_.toCharacterExperience(player.get_currentPooledExp()) >= int(_loc5_.params[0]))
                           {
                              return true;
                           }
                           break;
                        default:
                        case 1:
                     }
                  }
                  break;
               case 1:
                  if(param1.canOverLimit(player.getItemRepository().getAwakingCrystals()))
                  {
                     return true;
                  }
                  break;
               case 2:
                  if(param1.existsGettableBondTokenOrManaNode())
                  {
                     return true;
                  }
            }
         }
         return false;
      }
      
      public function matchRace(param1:Array, param2:OwnedCharacterLogic) : Boolean
      {
         var _loc5_:* = null as String;
         var _loc3_:Array = param2.get_races().copy();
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
      
      public function matchKeyword(param1:String, param2:OwnedCharacterLogic) : Boolean
      {
         var _loc5_:int = 0;
         var _loc6_:* = null as ActionSkillLogic;
         var _loc7_:* = null as String;
         var _loc8_:* = null as IMap;
         var _loc9_:* = null;
         var _loc10_:int = 0;
         var _loc11_:* = null as Option;
         var _loc12_:* = null as AbilityLogic;
         var _loc13_:* = null as LeaderAbilityLogic;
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
            loop2:
            switch(_loc5_)
            {
               case 0:
                  if(StringExtended.removeSpace(param2.get_name()).toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
                  if(StringExtended.removeSpace(param2.get_furigana()).toLowerCase().indexOf(param1) >= 0 || StringExtended.removeSpace(param2.get_furigana()).toLowerCase().indexOf(StringExtended.hiraganaToKatakana(param1)) >= 0)
                  {
                     return true;
                  }
                  break;
               case 1:
                  _loc6_ = param2.getSelfActionSkill();
                  if(StringExtended.removeSpace(_loc6_.values.name).toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
                  _loc7_ = StringExtended.removeSpace(_loc6_.getDescription(false));
                  if(_loc7_.toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
                  break;
               case 2:
                  _loc8_ = param2.getSelfIndexedAbilities();
                  _loc9_ = new IntMapKeysIterator(_loc8_.h);
                  while(Boolean(_loc9_.hasNext()))
                  {
                     _loc10_ = int(_loc9_.next());
                     _loc11_ = _loc8_.h[_loc10_];
                     switch(_loc11_.index)
                     {
                        case 0:
                           _loc12_ = _loc11_.params[0].ability;
                           _loc7_ = StringExtended.removeSpace(AbilityDescriptionSearchTools.normalize(_loc12_.getDescriptionWithSimplify(false,false)));
                           if(_loc7_.toLowerCase().indexOf(param1) >= 0)
                           {
                              return true;
                           }
                           break;
                        case 1:
                     }
                  }
                  break;
               case 3:
                  _loc11_ = param2.getLeaderAbility();
                  switch(_loc11_.index)
                  {
                     case 0:
                        _loc13_ = _loc11_.params[0];
                        break;
                     case 1:
                        break loop2;
                  }
                  if(StringExtended.removeSpace(_loc13_.name).toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
                  _loc7_ = StringExtended.removeSpace(AbilityDescriptionSearchTools.normalize(_loc13_.getDescriptionWithSimplify(false,false)));
                  if(_loc7_.toLowerCase().indexOf(param1) >= 0)
                  {
                     return true;
                  }
            }
         }
         return false;
      }
      
      public function match(param1:OwnedCharacterLogic) : Boolean
      {
         if(int(filterElements.length) != 0 && filterElements.indexOf(param1.get_element()) == -1)
         {
            return false;
         }
         if(int(filterRarities.length) != 0 && filterRarities.indexOf(param1.get_rarity()) == -1)
         {
            return false;
         }
         if(int(filterSpecialityTypes.length) != 0 && filterSpecialityTypes.indexOf(param1.specialityType) == -1)
         {
            return false;
         }
         if(int(filterStances.length) != 0 && filterStances.indexOf(param1.get_stance()) == -1)
         {
            return false;
         }
         if(int(filterRaces.length) != 0 && !matchRace(filterRaces,param1))
         {
            return false;
         }
         if(int(filterReinforceables.length) != 0 && !matchReinforceable(param1))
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

