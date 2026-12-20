package pinball.scene.encyclopedia.all
{
   import flash.Boot;
   import flash.geom.Rectangle;
   import haxe.IMap;
   import haxe.ds.Option;
   import jp.sipo.gipo.core.Gear;
   import jp.sipo.gipo.core.handler.GearDispatcherHandler;
   import jp.sipo.gipo.core.handler.GenericGearDispatcher;
   import pinball.common.data.encyclopedia.EncyclopediaKeywordLogic;
   import pinball.common.data.encyclopedia.EncyclopediaRepository;
   import pinball.common.data.localStore.MiscDataLogic;
   import pinball.common.data.scene.SceneKind;
   import pinball.common.data.scene.TransitionKind;
   import pinball.common.math._FloatInt.FloatInt_Impl_;
   import pinball.common.task.Delay;
   import pinball.common.tools.FunctionTools0;
   import pinball.common.tools.StringExtended;
   import pinball.common.tools._FunctionTools.BindImpl1_0;
   import pinball.common.tools._FunctionTools.BindImpl2_1;
   import pinball.common.tools._FunctionTools.BindImpl3_1;
   import pinball.config.core.DevConfig;
   import pinball.context.SectionCommand;
   import pinball.context.ViewSceneKind;
   import pinball.context.input.HookDispatcher;
   import pinball.context.remote.RemoteForLogic;
   import pinball.context.scene.LogicSceneTransition;
   import pinball.dialog.general.DialogContent;
   import pinball.dialog.general.GeneralDialog;
   import pinball.dialog.general.OkDialog;
   import pinball.dialog.processing.CloseBehavior;
   import pinball.dialog.processing.ProcessingDialogEntry;
   import pinball.dialog.processing.ProcessingDialogKind;
   import pinball.dialog.processing.ProcessingDialogManager;
   import pinball.dialog.processing.ServiceLauncher;
   import pinball.gbits.word.FWordLeiting;
   import pinball.remote.encyclopedia.unlockKeyword.EncyclopediaUnlockKeywordRemoteInput;
   import pinball.scene.encyclopedia.ChouonpuBehavior;
   import pinball.scene.encyclopedia.FuriganaComparator;
   import pinball.scene.encyclopedia.FuriganaOrder;
   import pinball.scene.encyclopedia.base.EncyclopediaListSceneBase;
   import pinball.ui.component.button.ButtonGroupLogic;
   import pinball.ui.component.button.ButtonGroupPeek;
   import pinball.ui.component.button.ButtonLogic;
   import pinball.ui.component.carousel.CarouselLogic;
   import pinball.ui.component.carousel.CarouselPeek;
   import pinball.ui.component.carousel.appearance.CarouselAppearancePreset;
   import pinball.ui.component.carousel.appearance._CarouselAppearanceConfig.CarouselAppearanceConfig_Impl_;
   import pinball.ui.component.inputText.InputTextLogic;
   import pinball.ui.component.inputText.InputTextPeek;
   import pinball.ui.component.inputText.InputTextViewOrder;
   import pinball.ui.component.list.core.VerticalListPeek;
   import pinball.ui.component.list.core.cell.CellEnabledState;
   import pinball.ui.component.list.encyclopedia.all.EncyclopediaAllKeywordListLogic;
   
   public class EncyclopediaAllKeywordListScene extends EncyclopediaListSceneBase implements EncyclopediaAllKeywordListScenePeek
   {
      
      public static var init__:Boolean;
      
      public static var KEYWORD_LETTER_AREA:Rectangle;
      
      public static var __meta__:* = {"fields":{"remote":{"absorb":["pinball.context.remote.RemoteForLogic"]}}};
      
      public var unreadButton:ButtonLogic;
      
      public var statusFilterKind:int;
      
      public var statusFilterButtonGroup:ButtonGroupLogic;
      
      public var searchKeywordInput:InputTextLogic;
      
      public var searchKeyword:Option;
      
      public var remote:RemoteForLogic;
      
      public var keywordsForList:Array;
      
      public var keywordList:EncyclopediaAllKeywordListLogic;
      
      public var keywordCarouselTouchArea:Rectangle;
      
      public var keywordCarouselConfig:Object;
      
      public var keywordCarousel:CarouselLogic;
      
      public var initialSearchKeywordInputText:String;
      
      public var initialScrollPosition:Number;
      
      public var furiganaComparator:FuriganaComparator;
      
      public var allKeywords:Array;
      
      public function EncyclopediaAllKeywordListScene(param1:LogicSceneTransition = undefined, param2:String = undefined, param3:Number = 0, param4:Object = undefined)
      {
         if(!Boot.skip_constructor)
         {
            super(ViewSceneKind.EncyclopediaAllKeywordList(this),param1,param4);
            var _loc5_:GenericGearDispatcher = didChangeViewSceneDispatcher;
            if(_loc5_.handlers == null)
            {
               _loc5_.handlers = [];
            }
            var _loc6_:GearDispatcherHandler = new GearDispatcherHandler(didChangeViewScene,{
               "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
               "lineNumber":82,
               "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
               "methodName":"new"
            });
            _loc5_.addBehavior(_loc5_.handlers,_loc6_);
            initialScrollPosition = param3;
            initialSearchKeywordInputText = param2;
            keywordsForList = [];
            searchKeyword = param2 != "" ? Option.Some([param2,StringExtended.hiraganaToKatakana(param2)]) : Option.None;
         }
      }
      
      public function update() : void
      {
         keywordList.update();
      }
      
      public function unlockKeywordRemoteInput(param1:EncyclopediaUnlockKeywordRemoteInput) : CloseBehavior
      {
         var _loc5_:int = 0;
         var _loc6_:int = 0;
         var _loc2_:* = param1.params[0];
         var _loc3_:* = _loc2_.encyclopedia_list.keys();
         var _loc4_:Array = [];
         while(Boolean(_loc3_.hasNext()))
         {
            _loc5_ = int(_loc3_.next());
            _loc4_.push(_loc5_);
         }
         if(int(_loc4_.length) <= 0)
         {
            return CloseBehavior.Close;
         }
         _loc5_ = 0;
         while(_loc5_ < int(_loc4_.length))
         {
            _loc6_ = int(_loc4_[_loc5_]);
            _loc5_++;
            globalLogic.getEncyclopediaInformationStatusMap().set(_loc6_,1);
         }
         var _loc7_:* = _loc2_.encyclopedia_list.keys();
         var _loc8_:Array = [];
         while(Boolean(_loc7_.hasNext()))
         {
            _loc5_ = int(_loc7_.next());
            _loc8_.push(_loc5_);
         }
         _loc5_ = int(_loc8_[0]);
         globalLogic.getEncyclopediaRepository().addUnlockedEpisodeCharacterIds(_loc5_);
         _loc6_ = int(_loc5_ % 100);
         var _loc9_:GeneralDialog = new OkDialog([DialogContent.TextWithContext("encyclopedia_dialog_message_keyword_just_unlocked",{"keyword_name":globalLogic.getEncyclopediaRepository().getKeywordLabel(int(Math.floor(_loc5_ / 100 + 1e-10 + 1e-10 + 1e-10)),_loc6_)})],new BindImpl2_1(FunctionTools0.expanded1,new BindImpl1_0(afterKeywordUnlocked,_loc5_).execute).execute);
         return CloseBehavior.CloseThenOpenDialog(_loc9_);
      }
      
      public function unlockKeywordAndResetList(param1:int) : void
      {
         var _loc7_:* = null as HookDispatcher;
         var _loc8_:int = 0;
         var _loc2_:ProcessingDialogManager = processingDialogManager;
         var _loc3_:ProcessingDialogEntry = _loc2_.open(ProcessingDialogKind.Connecting,Option.None);
         var _loc4_:ServiceLauncher = _loc2_.serviceLauncher;
         var _loc5_:Gear = _loc2_.gear;
         var _loc6_:Function = new BindImpl3_1(_loc2_.dialogInputHandler,_loc3_,unlockKeywordRemoteInput).execute;
         if(_loc4_.hookDispatcherProvider.isAlive())
         {
            _loc7_ = _loc4_.hookDispatcherProvider.createHookDispatcher(_loc6_,SectionCommand.EncyclopediaUnlockKeywordRemote);
            _loc5_.addChild(_loc7_,{
               "fileName":"pinball/dialog/processing/ServiceLauncher.hx",
               "lineNumber":36,
               "className":"pinball.dialog.processing.ServiceLauncher",
               "methodName":"startService"
            });
            _loc8_ = 100 * param1 + 1;
            remote.encyclopediaUnlockKeyword(_loc7_,[_loc8_]);
         }
      }
      
      public function statusFilterButtonClicked(param1:int) : void
      {
         statusFilterKind = param1;
         globalLogic.getMiscData().setEncyclopediaAllKeywordsStatusFilterKind(param1);
         applyKeywordsForList();
         refreshList();
      }
      
      public function setupSearchKeywordInput() : void
      {
         searchKeywordInput = new InputTextLogic("searchKeyword",initialSearchKeywordInputText,logic.asset.getUiString("encyclopedia_list_search_placeholder"),Option.Some(21),false);
         gear.addChild(searchKeywordInput,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":186,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"setupSearchKeywordInput"
         });
      }
      
      public function setupKeywordList() : void
      {
         applyKeywordsForList();
         keywordList = new EncyclopediaAllKeywordListLogic(keywordsForList,initialScrollPosition);
         gear.addChild(keywordList,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":172,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"setupKeywordList"
         });
         keywordList.set_cellEnabledResolver(Option.Some(keywordListEnabledResolver));
      }
      
      public function setupKeywordCarousel() : void
      {
         keywordCarousel = new CarouselLogic(0,"abcdefghijklmnopqrstuvwxyz".length,true);
         var _loc1_:Rectangle = globalLogic.getSafeArea();
         var _loc2_:Number = (_loc1_.width / EncyclopediaAllKeywordListScene.KEYWORD_LETTER_AREA.width - 1) / 2;
         var _loc3_:int = (_loc2_ < 0 ? int(_loc2_ - 1e-10) : int(_loc2_ + 1e-10)) - 1;
         var _loc4_:Number = EncyclopediaAllKeywordListScene.KEYWORD_LETTER_AREA.width * (_loc3_ * 2 + 3);
         keywordCarouselTouchArea = new Rectangle(-_loc4_ / 2,0,_loc4_,EncyclopediaAllKeywordListScene.KEYWORD_LETTER_AREA.height);
         keywordCarouselConfig = CarouselAppearanceConfig_Impl_.extend(CarouselAppearancePreset.normal,{
            "visiblePageCountForLeft":_loc3_,
            "visiblePageCountForRight":_loc3_,
            "indicatorVisibility":false
         });
         gear.addChild(keywordCarousel,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":164,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"setupKeywordCarousel"
         });
      }
      
      public function setupButtons() : void
      {
         var _loc5_:* = null as EncyclopediaKeywordLogic;
         var _loc6_:* = null as String;
         statusFilterButtonGroup = new ButtonGroupLogic(statusFilterButtonClicked,[0,1,2]);
         statusFilterButtonGroup.enableRadioButtonGroup(Option.Some(statusFilterKind));
         gear.addChild(statusFilterButtonGroup,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":194,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"setupButtons"
         });
         var _loc1_:ButtonLogic = ButtonLogic(statusFilterButtonGroup.get(2));
         var _loc2_:Array = allKeywords;
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         while(_loc4_ < int(_loc2_.length))
         {
            _loc5_ = _loc2_[_loc4_];
            _loc4_++;
            if(_loc5_.get_unread())
            {
               _loc3_++;
            }
         }
         _loc4_ = _loc3_;
         if(_loc4_ > 0)
         {
            _loc1_.showsBadge = true;
            _loc6_ = logic.asset.getUiString("common_number_exceeded_max_suffix");
            _loc1_.badgeText = Option.Some(StringExtended.commaSeparateWithMaxValue(FloatInt_Impl_.fromInt(_loc4_),FloatInt_Impl_.fromInt(99),_loc6_));
         }
         else
         {
            _loc1_.showsBadge = false;
            _loc1_.badgeText = Option.None;
         }
      }
      
      public function setSearchKeywordInputEnabled(param1:Boolean) : void
      {
         searchKeywordInput.set_enabled(true);
      }
      
      public function setCarouselEnabled(param1:Boolean) : void
      {
         keywordCarousel.set_enabled(param1);
      }
      
      override public function run() : void
      {
         super.run();
         allKeywords = globalLogic.getEncyclopediaRepository().getAllkeywords(false);
         var _loc1_:MiscDataLogic = globalLogic.getMiscData();
         var _loc2_:* = _loc1_.getEncyclopediaNewKeywordSummaryData();
         if(_loc2_.isNewCharacter || Boolean(_loc2_.isNewNpc) || Boolean(_loc2_.isNewWorld) || Boolean(_loc2_.isNewOthers))
         {
            _loc2_.isNewCharacter = false;
            _loc2_.isNewNpc = false;
            _loc2_.isNewWorld = false;
            _loc2_.isNewOthers = false;
            _loc1_.setEncyclopediaNewKeywordSummaryData(_loc2_);
         }
         furiganaComparator = new FuriganaComparator([FuriganaOrder.Seion,FuriganaOrder.Dakuon,FuriganaOrder.Handakuon,FuriganaOrder.Sutegana],ChouonpuBehavior.SeionCategory);
         statusFilterKind = _loc1_.getEncyclopediaAllKeywordsStatusFilterKind();
         setupKeywordCarousel();
         setupKeywordList();
         setupSearchKeywordInput();
         setupButtons();
         var _loc3_:GenericGearDispatcher = mainLoopUpdateDispatcher;
         if(_loc3_.handlers == null)
         {
            _loc3_.handlers = [];
         }
         var _loc4_:GearDispatcherHandler = new GearDispatcherHandler(update,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":134,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"run"
         });
         _loc3_.addBehavior(_loc3_.handlers,_loc4_);
         _loc3_ = keywordCarousel.startSwipeDispatcher;
         if(_loc3_.handlers == null)
         {
            _loc3_.handlers = [];
         }
         _loc4_ = new GearDispatcherHandler(keywordList.cancelScroll,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":135,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"run"
         });
         _loc3_.addBehavior(_loc3_.handlers,_loc4_);
         _loc3_ = keywordCarousel.changePageDispatcher;
         if(_loc3_.handlers == null)
         {
            _loc3_.handlers = [];
         }
         _loc4_ = new GearDispatcherHandler(keywordCarouselChangePageHandler,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":136,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"run"
         });
         _loc3_.addBehavior(_loc3_.handlers,_loc4_);
         keywordList.addScrollBeganHandler(keywordCarousel.cancelSwipe);
         keywordList.addFirstLetterChangeDispatcher(changeFirstLetterHandler);
         keywordList.addSelectHandler(keywordListSelectHandler);
         _loc3_ = searchKeywordInput.changeDispatcher;
         if(_loc3_.handlers == null)
         {
            _loc3_.handlers = [];
         }
         _loc4_ = new GearDispatcherHandler(changeKeywordInput,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":140,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"run"
         });
         _loc3_.addBehavior(_loc3_.handlers,_loc4_);
      }
      
      public function refreshList() : void
      {
         keywordList.refreshKeywords(keywordsForList);
         keywordList.setInitialScrollPositon(0);
         keywordList.scroll.setScrollY(0);
         keywordCarousel.gotoPage(0);
         EncyclopediaAllKeywordListSceneViewOrder(viewSceneOrder).updateList();
      }
      
      public function onSearchCharacter(param1:String) : void
      {
         searchKeyword = param1 != null ? Option.Some([param1,StringExtended.hiraganaToKatakana(param1)]) : Option.None;
         applyKeywordsForList();
         refreshList();
      }
      
      public function okSelectedHandler() : void
      {
         var _gthis:EncyclopediaAllKeywordListScene = this;
         Delay.delay(function():Boolean
         {
            _gthis.searchKeywordInput.clearText();
            return _gthis.searchKeywordInput.set_enabled(true);
         },1);
      }
      
      public function keywordListSelectHandler(param1:EncyclopediaKeywordLogic) : void
      {
         if(param1.get_isLocked())
         {
            openUnlockDialog(param1.id,new BindImpl1_0(unlockKeywordAndResetList,param1.id).execute);
         }
         else
         {
            changeSceneToKeywordDetail(param1.id);
         }
      }
      
      public function keywordListEnabledResolver(param1:EncyclopediaKeywordLogic) : CellEnabledState
      {
         if(param1.get_isLocked() == true)
         {
            return CellEnabledState.DisabledVisual;
         }
         return CellEnabledState.Enabled;
      }
      
      public function keywordFilter(param1:EncyclopediaKeywordLogic) : Boolean
      {
         var _loc3_:* = null as Array;
         var _loc4_:int = 0;
         var _loc5_:* = null as String;
         if(statusFilterKind == 2 && !param1.get_unread())
         {
            return false;
         }
         if(statusFilterKind == 1 && !param1.get_isLocked())
         {
            return false;
         }
         var _loc2_:Option = searchKeyword;
         switch(_loc2_.index)
         {
            case 0:
               _loc3_ = _loc2_.params[0];
               _loc4_ = 0;
               while(_loc4_ < int(_loc3_.length))
               {
                  _loc5_ = _loc3_[_loc4_];
                  _loc4_++;
                  if(param1.name.toLowerCase().indexOf(_loc5_.toLowerCase()) >= 0 || param1.furigana.toLowerCase().indexOf(_loc5_.toLowerCase()) >= 0)
                  {
                     return true;
                  }
               }
               return false;
            default:
            case 1:
         }
         return true;
      }
      
      public function keywordCarouselChangePageHandler(param1:int, param2:int) : void
      {
         keywordList.scrollToFirstLetter(param2);
      }
      
      public function hasFirstLetter(param1:int) : Boolean
      {
         return keywordList.hasKeywordStartFrom(param1);
      }
      
      public function getStatusFilterButtonGroup() : ButtonGroupPeek
      {
         return statusFilterButtonGroup;
      }
      
      public function getSearchKeywordInput() : InputTextPeek
      {
         return searchKeywordInput;
      }
      
      public function getKeywordCarouselTouchArea() : Rectangle
      {
         return keywordCarouselTouchArea;
      }
      
      public function getKeywordCarouselOneLetterArea() : Rectangle
      {
         return EncyclopediaAllKeywordListScene.KEYWORD_LETTER_AREA;
      }
      
      public function getKeywordCarouselConfig() : Object
      {
         return keywordCarouselConfig;
      }
      
      public function getKeywordCarousel() : CarouselPeek
      {
         return keywordCarousel;
      }
      
      public function getAllKeywordList() : VerticalListPeek
      {
         return keywordList;
      }
      
      public function didChangeViewScene() : void
      {
         searchKeywordInput.setViewOrder(EncyclopediaAllKeywordListSceneViewOrder(viewSceneOrder).getSearchKeywordInputViewOrder());
         var _loc1_:GenericGearDispatcher = searchKeywordInput.beginTextInputDispatcher;
         var _loc2_:Function = new BindImpl1_0(setCarouselEnabled,false).execute;
         if(_loc1_.handlers == null)
         {
            _loc1_.handlers = [];
         }
         var _loc3_:GearDispatcherHandler = new GearDispatcherHandler(_loc2_,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":231,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"didChangeViewScene"
         });
         _loc1_.addBehavior(_loc1_.handlers,_loc3_);
         _loc1_ = searchKeywordInput.endTextInputDispatcher;
         _loc2_ = new BindImpl1_0(setCarouselEnabled,true).execute;
         if(_loc1_.handlers == null)
         {
            _loc1_.handlers = [];
         }
         _loc3_ = new GearDispatcherHandler(_loc2_,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":232,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"didChangeViewScene"
         });
         _loc1_.addBehavior(_loc1_.handlers,_loc3_);
         _loc1_ = keywordCarousel.startSlideDispatcher;
         _loc2_ = new BindImpl1_0(setSearchKeywordInputEnabled,false).execute;
         if(_loc1_.handlers == null)
         {
            _loc1_.handlers = [];
         }
         _loc3_ = new GearDispatcherHandler(_loc2_,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":234,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"didChangeViewScene"
         });
         _loc1_.addBehavior(_loc1_.handlers,_loc3_);
         _loc1_ = keywordCarousel.endSlideDispatcher;
         _loc2_ = new BindImpl1_0(setSearchKeywordInputEnabled,true).execute;
         if(_loc1_.handlers == null)
         {
            _loc1_.handlers = [];
         }
         _loc3_ = new GearDispatcherHandler(_loc2_,{
            "fileName":"pinball/scene/encyclopedia/all/EncyclopediaAllKeywordListScene.hx",
            "lineNumber":235,
            "className":"pinball.scene.encyclopedia.all.EncyclopediaAllKeywordListScene",
            "methodName":"didChangeViewScene"
         });
         _loc1_.addBehavior(_loc1_.handlers,_loc3_);
         searchKeywordInput.set_enabled(true);
      }
      
      public function dataCompareByFurigana(param1:EncyclopediaKeywordLogic, param2:EncyclopediaKeywordLogic) : int
      {
         if(param1.furigana == param2.furigana)
         {
            return param1.id - param2.id;
         }
         return furiganaComparator.compare(param1.furigana,param2.furigana);
      }
      
      public function changeSceneToKeywordDetail(param1:int) : void
      {
         var _loc5_:* = null as EncyclopediaKeywordLogic;
         var _loc2_:Array = keywordsForList;
         var _loc3_:Array = [];
         var _loc4_:int = 0;
         while(_loc4_ < int(_loc2_.length))
         {
            _loc5_ = _loc2_[_loc4_];
            _loc4_++;
            if(!_loc5_.get_isLocked())
            {
               _loc3_.push(_loc5_);
            }
         }
         var _loc6_:Array = [];
         _loc4_ = 0;
         while(_loc4_ < int(_loc3_.length))
         {
            _loc5_ = _loc3_[_loc4_];
            _loc4_++;
            _loc6_.push(_loc5_.id);
         }
         if(_loc6_.indexOf(param1) == -1)
         {
            _loc6_.push(param1);
         }
         _loc4_ = _loc6_.indexOf(param1);
         sceneKind = Option.Some(SceneKind.EncyclopediaAllKeywordList(searchKeywordInput == null ? initialSearchKeywordInputText : searchKeywordInput.text,keywordList.scroll.y));
         changeSceneWithPushBackScene(TransitionKind.BlackOut(SceneKind.EncyclopediaKeywordDetails(_loc6_,_loc4_)));
      }
      
      public function changeKeywordInput(param1:String) : void
      {
         var characterName:String;
         var text:String = param1;
         var _gthis:EncyclopediaAllKeywordListScene = this;
         if(!DevConfig.characterSearchWordFilter || text == "")
         {
            onSearchCharacter(text);
         }
         else
         {
            characterName = text;
            FWordLeiting.FiltrateSensitive(characterName,function(param1:String):void
            {
               if(characterName != param1)
               {
                  _gthis.openDialog(new OkDialog([DialogContent.Text("search_character_name_have_sensitive_word")],new BindImpl2_1(FunctionTools0.expanded1,_gthis.okSelectedHandler).execute));
                  _gthis.searchKeywordInput.set_enabled(false);
               }
               else
               {
                  _gthis.onSearchCharacter(text);
               }
            });
         }
      }
      
      public function changeFirstLetterHandler() : void
      {
         keywordCarousel.gotoPageWithAnimation(keywordList.currentFirstLetter);
      }
      
      public function applyKeywordsForList() : void
      {
         var _loc5_:* = null as EncyclopediaKeywordLogic;
         var _loc1_:Array = allKeywords;
         var _loc2_:Function = keywordFilter;
         var _loc3_:Array = [];
         var _loc4_:int = 0;
         while(_loc4_ < int(_loc1_.length))
         {
            _loc5_ = _loc1_[_loc4_];
            _loc4_++;
            if(Boolean(_loc2_(_loc5_)))
            {
               _loc3_.push(_loc5_);
            }
         }
         keywordsForList = _loc3_;
         keywordsForList.sort(dataCompareByFurigana);
         sceneKind = Option.Some(SceneKind.EncyclopediaAllKeywordList(searchKeywordInput == null ? initialSearchKeywordInputText : searchKeywordInput.text,0));
      }
      
      public function afterKeywordUnlocked(param1:int) : void
      {
         applyKeywordsForList();
         changeSceneToKeywordDetail(int(Math.floor(param1 / 100 + 1e-10 + 1e-10 + 1e-10)));
      }
   }
}

