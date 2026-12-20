package pinball.ui.component.inputText
{
   import flash.Boot;
   import flash.Lib;
   import flash.display.InteractiveObject;
   import flash.events.Event;
   import flash.events.FocusEvent;
   import flash.events.KeyboardEvent;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.text.Font;
   import flash.text.SoftKeyboardType;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import flash.ui.Keyboard;
   import haxe.Timer;
   import haxe.ds.Option;
   import jp.sipo.gipo.core.GearHolderImpl;
   import jp.sipo.gipo.core.handler.CancelKey;
   import jp.sipo.gipo.core.handler.GearDispatcherHandler;
   import jp.sipo.gipo.core.handler.GenericGearDispatcher;
   import pinball.common.lock.LockKey;
   import pinball.common.tools.FunctionTools0;
   import pinball.common.tools._FunctionTools.BindImpl1_0;
   import pinball.common.tools._FunctionTools.BindImpl2_1;
   import pinball.common.tools._FunctionTools.BindImpl3_0;
   import pinball.context.global.GlobalLogicForSection;
   import pinball.context.input.HookEntrance;
   import pinball.context.screenSize.ScreenSizeForSection;
   import pinball.error.ClientError;
   import pinball.font.Fonts;
   import pinball.productionView.FocusableView;
   import pinball.productionView.ProductionView;
   import pinball.productionView.ProductionViewDiffuseKey;
   import pinball.ui.component.inputText._PasswordString.PasswordString_Impl_;
   import pinball.ui.display.ExclamationImage;
   import pinball.ui.display.image.ErrorBorderBoxImage;
   import pinball.ui.display.image.WhiteBorderBoxImage;
   import pinball.ui.text.TextLayoutTools;
   import starling.core.Starling;
   import starling.display.DisplayObject;
   import starling.display.DisplayObjectContainer;
   import starling.display.Quad;
   import starling.display.Sprite;
   import starling.events.Touch;
   import starling.events.TouchPhase;
   import starling.text.TextField;
   import starling.utils.Align;
   
   public class InputTextView extends GearHolderImpl implements InputTextViewOrder
   {
      
      public static var __meta__:* = {"fields":{
         "view":{"absorb":["pinball.productionView.ProductionView"]},
         "screenSize":{"absorb":["pinball.context.screenSize.ScreenSizeForSection"]},
         "focusableProductionView":{"absorb":["pinball.productionView.FocusableView"]},
         "globalLogic":{"absorb":["pinball.context.global.GlobalLogicForSection"]},
         "layerToPutGuard":{"absorbWithKey":["pinball.productionView.ProductionViewDiffuseKey","StarlingInstantMessageLayer"]}
      }};
      
      public var view:ProductionView;
      
      public var starlingTextField:starling.text.TextField;
      
      public var stageTextRegion:Option;
      
      public var scrollLockKey:Option;
      
      public var screenSize:ScreenSizeForSection;
      
      public var peek:InputTextPeek;
      
      public var passwordMaskCharacter:String;
      
      public var parentLayer:Sprite;
      
      public var layerToPutGuard:DisplayObjectContainer;
      
      public var layer:Sprite;
      
      public var initialWidth:Number;
      
      public var initialHeight:Number;
      
      public var hitQuad:Quad;
      
      public var guardLayer:Sprite;
      
      public var globalLogic:GlobalLogicForSection;
      
      public var focusableProductionView:FocusableView;
      
      public var exclamationImage:ExclamationImage;
      
      public var errorBorderBox:ErrorBorderBoxImage;
      
      public var currentShowingFlashText:Option;
      
      public var borderBox:WhiteBorderBoxImage;
      
      public var _fontSize:Number;
      
      public var _borderBoxVisible:Boolean;
      
      public var _align:InputTextAlign;
      
      public function InputTextView(param1:InputTextPeek = undefined, param2:Number = 0, param3:Option = undefined)
      {
         var _loc4_:Number = NaN;
         if(!Boot.skip_constructor)
         {
            super();
            peek = param1;
            initialWidth = param2;
            switch(param3.index)
            {
               case 0:
                  _loc4_ = Number(param3.params[0]);
                  break;
               case 1:
                  _loc4_ = 96;
            }
            initialHeight = _loc4_;
            layer = new Sprite();
            guardLayer = new Sprite();
            currentShowingFlashText = Option.None;
            _fontSize = 48;
            stageTextRegion = Option.None;
            _align = InputTextAlign.Center;
            _borderBoxVisible = true;
            scrollLockKey = Option.None;
            gear.addRunHandler(run,{
               "fileName":"pinball/ui/component/inputText/InputTextView.hx",
               "lineNumber":190,
               "className":"pinball.ui.component.inputText.InputTextView",
               "methodName":"new"
            });
         }
      }
      
      public static function inputTextAlignToTextFormatAlign(param1:InputTextAlign) : String
      {
         switch(param1.index)
         {
            case 0:
               return TextFormatAlign.CENTER;
            case 1:
               return TextFormatAlign.LEFT;
            case 2:
               return TextFormatAlign.RIGHT;
            default:
               return undefined;
         }
      }
      
      public static function inputTextAlignToHorizontalAlign(param1:InputTextAlign) : String
      {
         switch(param1.index)
         {
            case 0:
               return Align.CENTER;
            case 1:
               return Align.LEFT;
            case 2:
               return Align.RIGHT;
            default:
               return undefined;
         }
      }
      
      public static function fromArea(param1:InputTextPeek, param2:Sprite, param3:Rectangle) : InputTextView
      {
         var _loc4_:InputTextView = new InputTextView(param1,param3.width,Option.Some(param3.height));
         _loc4_.setParentLayer(param2);
         _loc4_.layer.x = param3.x;
         _loc4_.layer.y = param3.y;
         return _loc4_;
      }
      
      public function touch(param1:Touch) : void
      {
         var _loc2_:* = null as DisplayObject;
         var _loc3_:* = null as Point;
         if(param1.phase == TouchPhase.BEGAN)
         {
            if(param1.isPrimary && param1.isTouching(hitQuad))
            {
               peek.viewInputDispatcher.instant(InputTextInput.Began,{
                  "fileName":"pinball/ui/component/inputText/InputTextView.hx",
                  "lineNumber":308,
                  "className":"pinball.ui.component.inputText.InputTextView",
                  "methodName":"sendInput"
               });
            }
            else
            {
               _loc2_ = gear.absorbWithKey(ProductionViewDiffuseKey.StarlingSceneLayer,{
                  "fileName":"pinball/ui/component/inputText/InputTextView.hx",
                  "lineNumber":508,
                  "className":"pinball.ui.component.inputText.InputTextView",
                  "methodName":"touch"
               });
               _loc3_ = param1.getLocation(_loc2_);
               if(_loc3_.y < globalLogic.getMaxRect().height)
               {
                  peek.viewInputDispatcher.instant(InputTextInput.Ended,{
                     "fileName":"pinball/ui/component/inputText/InputTextView.hx",
                     "lineNumber":308,
                     "className":"pinball.ui.component.inputText.InputTextView",
                     "methodName":"sendInput"
                  });
               }
            }
         }
      }
      
      public function textKeyUpHandler(param1:KeyboardEvent) : void
      {
         if(param1.keyCode == Keyboard.ENTER)
         {
            peek.viewInputDispatcher.instant(InputTextInput.Ended,{
               "fileName":"pinball/ui/component/inputText/InputTextView.hx",
               "lineNumber":308,
               "className":"pinball.ui.component.inputText.InputTextView",
               "methodName":"sendInput"
            });
         }
      }
      
      public function textChangeHandler(param1:flash.text.TextField, param2:Event) : void
      {
         var _loc3_:* = null as String;
         if(Boolean(peek.displayAsPassword))
         {
            peek.viewInputDispatcher.instant(InputTextInput.EditPassword,{
               "fileName":"pinball/ui/component/inputText/InputTextView.hx",
               "lineNumber":308,
               "className":"pinball.ui.component.inputText.InputTextView",
               "methodName":"sendInput"
            });
         }
         else
         {
            _loc3_ = replaceNewLineToSpace(param1.text);
            param1.text = _loc3_;
            peek.viewInputDispatcher.instant(InputTextInput.Edit(_loc3_),{
               "fileName":"pinball/ui/component/inputText/InputTextView.hx",
               "lineNumber":308,
               "className":"pinball.ui.component.inputText.InputTextView",
               "methodName":"sendInput"
            });
         }
      }
      
      public function set_y(param1:Number) : Number
      {
         return layer.y = param1;
      }
      
      public function set_x(param1:Number) : Number
      {
         return layer.x = param1;
      }
      
      public function set_width(param1:Number) : Number
      {
         resizeWidth(param1);
         return borderBox.width;
      }
      
      public function set_height(param1:Number) : Number
      {
         resizeHeight(param1);
         return borderBox.height;
      }
      
      public function set_fontSize(param1:Number) : Number
      {
         _fontSize = param1;
         if(starlingTextField != null)
         {
            starlingTextField.format.size = _fontSize;
         }
         return _fontSize;
      }
      
      public function set_borderBoxVisible(param1:Boolean) : Boolean
      {
         _borderBoxVisible = param1;
         if(borderBox != null)
         {
            borderBox.visible = _borderBoxVisible;
         }
         return _borderBoxVisible;
      }
      
      public function set_align(param1:InputTextAlign) : InputTextAlign
      {
         _align = param1;
         if(starlingTextField != null)
         {
            starlingTextField.format.horizontalAlign = InputTextView.inputTextAlignToHorizontalAlign(_align);
         }
         return _align;
      }
      
      public function setParentLayer(param1:Sprite) : void
      {
         param1.addChild(layer);
      }
      
      public function setFlashFocus(param1:InteractiveObject) : void
      {
         Lib.current.stage.focus = param1;
      }
      
      public function sendInput(param1:InputTextInput) : void
      {
         peek.viewInputDispatcher.instant(param1,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":308,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"sendInput"
         });
      }
      
      public function run() : void
      {
         var _loc1_:GenericGearDispatcher = focusableProductionView.drawDispatcher;
         if(_loc1_.handlers == null)
         {
            _loc1_.handlers = [];
         }
         var _loc2_:GearDispatcherHandler = new GearDispatcherHandler(draw,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":195,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"run"
         });
         _loc1_.addBehavior(_loc1_.handlers,_loc2_);
         var _loc3_:CancelKey = _loc2_;
         gear.disposeTask(new BindImpl1_0(focusableProductionView.drawDispatcher.remove,_loc3_).execute,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":196,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"run"
         });
         var _loc4_:GenericGearDispatcher = focusableProductionView.touchDispatcher;
         if(_loc4_.handlers == null)
         {
            _loc4_.handlers = [];
         }
         var _loc5_:GearDispatcherHandler = new GearDispatcherHandler(touch,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":198,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"run"
         });
         _loc4_.addBehavior(_loc4_.handlers,_loc5_);
         var _loc6_:CancelKey = _loc5_;
         gear.disposeTask(new BindImpl1_0(focusableProductionView.touchDispatcher.remove,_loc6_).execute,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":199,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"run"
         });
         passwordMaskCharacter = view.asset.getUiString("input_text_password_mask");
         borderBox = new WhiteBorderBoxImage(view.asset);
         borderBox.height = initialHeight;
         borderBox.visible = get_borderBoxVisible();
         layer.addChild(borderBox);
         errorBorderBox = new ErrorBorderBoxImage(view.asset);
         errorBorderBox.height = initialHeight;
         layer.addChild(errorBorderBox);
         errorBorderBox.visible = false;
         exclamationImage = new ExclamationImage(view.asset);
         exclamationImage.y = exclamationImage.width * 0.25;
         exclamationImage.visible = false;
         layer.addChild(exclamationImage);
         hitQuad = new Quad(borderBox.width,initialHeight,16711680);
         hitQuad.alpha = 0;
         layer.addChild(hitQuad);
         var _loc7_:Quad = new Quad(globalLogic.getMaxRect().width,847,0);
         _loc7_.y = globalLogic.getMaxRect().height - 847;
         _loc7_.alpha = 0;
         guardLayer.addChild(_loc7_);
         guardLayer.touchable = false;
         var _loc8_:Number = hitQuad.height;
         starlingTextField = new starling.text.TextField(1,_loc8_ < 0 ? int(_loc8_ - 1e-10) : int(_loc8_ + 1e-10),getDisplayText());
         starlingTextField.format.color = peek.text.length > 0 ? 4473924 : 12303291;
         starlingTextField.format.size = _fontSize;
         starlingTextField.format.font = Fonts.get_defaultFont().fontName;
         starlingTextField.format.kerning = false;
         starlingTextField.format.horizontalAlign = InputTextView.inputTextAlignToHorizontalAlign(get_align());
         starlingTextField.format.verticalAlign = Align.CENTER;
         starlingTextField.wordWrap = Boolean(peek.multiline);
         starlingTextField.touchable = false;
         layer.addChild(starlingTextField);
         resizeWidth(initialWidth);
         resizeHeight(initialHeight);
         gear.disposeTask(disposeFlashTextField,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":243,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"run"
         });
      }
      
      public function resizeWidth(param1:Number) : void
      {
         hitQuad.width = param1;
         borderBox.width = param1;
         errorBorderBox.width = param1;
         var _loc2_:int = param1 < 0 ? int(param1 - 1e-10) : int(param1 + 1e-10);
         starlingTextField.width = _loc2_;
         exclamationImage.x = param1 - exclamationImage.width * 0.25;
      }
      
      public function resizeHeight(param1:Number) : void
      {
         hitQuad.height = param1;
         borderBox.height = param1;
         errorBorderBox.height = param1;
         var _loc2_:int = param1 < 0 ? int(param1 - 1e-10) : int(param1 + 1e-10);
         starlingTextField.height = _loc2_;
      }
      
      public function replaceNewLineToSpace(param1:String) : String
      {
         var _loc2_:String = StringTools.replace(param1,"\r\n"," ");
         _loc2_ = StringTools.replace(_loc2_,"\r"," ");
         return StringTools.replace(_loc2_,"\n"," ");
      }
      
      public function get_y() : Number
      {
         return layer.y;
      }
      
      public function get_x() : Number
      {
         return layer.x;
      }
      
      public function get_width() : Number
      {
         return borderBox.width;
      }
      
      public function get_height() : Number
      {
         return borderBox.height;
      }
      
      public function get_fontSize() : Number
      {
         return _fontSize;
      }
      
      public function get_borderBoxVisible() : Boolean
      {
         return _borderBoxVisible;
      }
      
      public function get_align() : InputTextAlign
      {
         return _align;
      }
      
      public function getStageTextRegion() : Rectangle
      {
         var _loc1_:Number = Number(screenSize.scale);
         var _loc2_:Point = layer.localToGlobal(new Point());
         _loc2_.x += 12;
         _loc2_.y += 4;
         var _loc3_:Number = hitQuad.width - 12;
         var _loc4_:Number = hitQuad.height - 4;
         var _loc5_:Rectangle = Starling.current.viewPort;
         return new Rectangle(_loc5_.x + _loc2_.x * _loc1_,_loc5_.y + _loc2_.y * _loc1_,_loc3_ * _loc1_,_loc4_ * _loc1_);
      }
      
      public function getPasswordText() : String
      {
         var _loc1_:* = null as Option;
         var _loc2_:* = null as flash.text.TextField;
         if(!Boolean(peek.displayAsPassword))
         {
            _loc1_ = currentShowingFlashText;
            switch(_loc1_.index)
            {
               case 0:
                  break;
               case 1:
                  Boot.lastError = new Error();
                  throw new ClientError(3281,"パスワードのテキスト入力ではありません。");
            }
         }
         _loc1_ = currentShowingFlashText;
         switch(_loc1_.index)
         {
            case 0:
               _loc2_ = _loc1_.params[0];
               break;
            case 1:
               Boot.lastError = new Error();
               throw new ClientError(3280,"編集中のテキストは存在しません。");
         }
         return PasswordString_Impl_._new(_loc2_.text);
      }
      
      public function getDisplayText() : String
      {
         var _loc1_:* = null as Array;
         var _loc2_:int = 0;
         var _loc3_:int = 0;
         if(peek.text.length == 0)
         {
            return peek.placeholder;
         }
         if(Boolean(peek.displayAsPassword))
         {
            _loc1_ = [];
            _loc2_ = 0;
            _loc3_ = peek.text.length;
            while(_loc2_ < _loc3_)
            {
               _loc2_++;
               _loc1_.push(passwordMaskCharacter);
            }
            return _loc1_.join("");
         }
         return peek.text;
      }
      
      public function focusTextInput() : void
      {
         var _loc1_:Option = currentShowingFlashText;
         switch(_loc1_.index)
         {
            case 0:
               setFlashFocus(_loc1_.params[0]);
               break;
            default:
            case 1:
         }
      }
      
      public function flashTextFocusOutHandler(param1:FocusEvent) : void
      {
         if(peek.get_isTextInputting())
         {
            focusTextInput();
         }
      }
      
      public function endTextInput() : void
      {
         if(currentShowingFlashText.index == 1)
         {
            return;
         }
         Lib.current.stage.focus = null;
         applyDisplayText();
      }
      
      public function draw(param1:int) : void
      {
         var _loc3_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc9_:* = null as flash.text.TextField;
         var _loc10_:* = null as Rectangle;
         var _loc2_:InputTextErrorAnimationState = peek.errorAnimationState;
         switch(_loc2_.index)
         {
            case 0:
               errorBorderBox.visible = false;
               exclamationImage.visible = false;
               break;
            case 1:
               errorBorderBox.visible = true;
               exclamationImage.visible = true;
               _loc3_ = int(_loc2_.params[0]) / int(_loc2_.params[1]);
               _loc4_ = (_loc3_ < 0.5 ? _loc3_ : 1 - _loc3_) * 2;
               _loc5_ = -_loc4_ * (_loc4_ - 2);
               _loc6_ = 1 - _loc5_ + 3 * _loc5_;
               exclamationImage.scale = _loc6_;
               break;
            case 2:
               exclamationImage.scale = 1;
         }
         var _loc7_:Option = stageTextRegion;
         var _loc8_:Option = currentShowingFlashText;
         if(_loc8_.index == 0)
         {
            _loc9_ = _loc8_.params[0];
            if(_loc7_.index == 0)
            {
               _loc10_ = _loc7_.params[0];
               _loc9_.y = _loc10_.y + Math.max(0,(_loc10_.height - _loc9_.textHeight) / 2);
            }
         }
      }
      
      public function disposeFlashTextField() : void
      {
         var _loc2_:* = null as flash.text.TextField;
         var _loc3_:* = null as Option;
         var _loc4_:* = null as Function;
         var _loc1_:Option = currentShowingFlashText;
         switch(_loc1_.index)
         {
            case 0:
               _loc2_ = _loc1_.params[0];
               if(Lib.current.stage.focus == _loc2_)
               {
                  Lib.current.stage.focus = null;
               }
               Lib.current.stage.removeChild(_loc2_);
               currentShowingFlashText = Option.None;
               layerToPutGuard.removeChild(guardLayer,false);
               _loc3_ = scrollLockKey;
               _loc4_ = focusableProductionView.requestUnlockScroll;
               switch(_loc3_.index)
               {
                  case 0:
                     _loc4_(_loc3_.params[0]);
                     break;
                  default:
                  case 1:
               }
               scrollLockKey = Option.None;
               break;
            default:
            case 1:
         }
      }
      
      public function beginTextInput() : void
      {
         var _loc2_:Boolean = false;
         var _loc3_:* = null as flash.text.TextField;
         var _loc6_:* = null as String;
         var _loc1_:Option = currentShowingFlashText;
         if(_loc1_.index == 0)
         {
            _loc3_ = _loc1_.params[0];
            _loc2_ = true;
         }
         else
         {
            _loc2_ = false;
         }
         if(_loc2_)
         {
            Boot.lastError = new Error();
            throw new ClientError(4203,"既にFlashテキストフィールドが存在します");
         }
         var _loc4_:Number = Number(screenSize.scale);
         _loc3_ = new flash.text.TextField();
         var _loc5_:Rectangle = getStageTextRegion();
         stageTextRegion = Option.Some(_loc5_);
         _loc3_.embedFonts = true;
         _loc3_.type = TextFieldType.INPUT;
         _loc3_.needsSoftKeyboard = true;
         _loc3_.displayAsPassword = Boolean(peek.displayAsPassword);
         switch(peek.softKeyboardKind.index)
         {
            case 0:
               _loc6_ = SoftKeyboardType.DEFAULT;
               break;
            case 1:
               _loc6_ = SoftKeyboardType.NUMBER;
         }
         _loc3_.softKeyboard = _loc6_;
         var _loc7_:TextFormat = new TextFormat(Fonts.get_defaultFont().fontName,_fontSize * _loc4_,4473924);
         _loc7_.align = InputTextView.inputTextAlignToTextFormatAlign(get_align());
         _loc3_.defaultTextFormat = _loc7_;
         if(Boolean(peek.multiline))
         {
            _loc3_.wordWrap = true;
            _loc3_.multiline = true;
            _loc3_.y = _loc5_.y;
         }
         var _loc8_:Number = Boolean(peek.multiline) ? _loc5_.height : 70 * _loc4_;
         _loc3_.width = _loc5_.width;
         _loc3_.height = _loc8_;
         _loc3_.text = peek.text;
         _loc3_.x = _loc5_.x;
         _loc3_.y = _loc5_.y + Math.max(0,(_loc5_.height - _loc3_.textHeight) / 2);
         _loc3_.setSelection(_loc3_.text.length,_loc3_.length);
         var _loc9_:Function = new BindImpl2_1(textChangeHandler,_loc3_).execute;
         _loc3_.addEventListener(Event.CHANGE,_loc9_);
         gear.disposeTask(new BindImpl3_0(_loc3_.removeEventListener,Event.CHANGE,_loc9_,false).execute,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":369,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"beginTextInput"
         });
         _loc3_.addEventListener(FocusEvent.FOCUS_OUT,flashTextFocusOutHandler);
         gear.disposeTask(new BindImpl3_0(_loc3_.removeEventListener,FocusEvent.FOCUS_OUT,flashTextFocusOutHandler,false).execute,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":372,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"beginTextInput"
         });
         Lib.current.stage.addChild(_loc3_);
         Timer.delay(focusTextInput,200);
         var _loc10_:Function = new BindImpl2_1(FunctionTools0.expanded1,_loc3_.requestSoftKeyboard).execute;
         _loc3_.addEventListener(FocusEvent.FOCUS_IN,_loc10_);
         gear.disposeTask(new BindImpl3_0(_loc3_.removeEventListener,FocusEvent.FOCUS_IN,_loc10_,false).execute,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":382,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"beginTextInput"
         });
         _loc3_.addEventListener(KeyboardEvent.KEY_UP,textKeyUpHandler);
         gear.disposeTask(new BindImpl3_0(_loc3_.removeEventListener,KeyboardEvent.KEY_UP,textKeyUpHandler,false).execute,{
            "fileName":"pinball/ui/component/inputText/InputTextView.hx",
            "lineNumber":386,
            "className":"pinball.ui.component.inputText.InputTextView",
            "methodName":"beginTextInput"
         });
         currentShowingFlashText = Option.Some(_loc3_);
         layerToPutGuard.addChild(guardLayer);
         scrollLockKey = Option.Some(focusableProductionView.requestLockScroll());
         starlingTextField.visible = false;
      }
      
      public function applyDisplayText() : void
      {
         var _loc1_:String = getDisplayText();
         var _loc2_:String = _loc1_;
         if(peek.text.length > 0)
         {
            switch(currentShowingFlashText.index)
            {
               case 0:
                  _loc2_ = TextLayoutTools.getDisplayableTextWithinArea(starlingTextField,_loc1_);
                  break;
               default:
               case 1:
            }
         }
         disposeFlashTextField();
         starlingTextField.visible = true;
         starlingTextField.text = _loc2_;
         if(peek.text.length == 0)
         {
            starlingTextField.format.color = 12303291;
         }
         else
         {
            starlingTextField.format.color = 4473924;
         }
      }
   }
}

