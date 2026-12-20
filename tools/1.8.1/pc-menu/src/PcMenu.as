package
{
   import flash.desktop.NativeApplication;
   import flash.display.Graphics;
   import flash.display.NativeWindow;
   import flash.display.NativeWindowDisplayState;
   import flash.display.Screen;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.display.Stage;
   import flash.events.Event;
   import flash.events.KeyboardEvent;
   import flash.events.MouseEvent;
   import flash.events.NativeWindowBoundsEvent;
   import flash.events.TimerEvent;
   import flash.filters.DropShadowFilter;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.filesystem.File;
   import flash.filesystem.FileMode;
   import flash.filesystem.FileStream;
   import flash.media.SoundMixer;
   import flash.media.SoundTransform;
   import flash.system.ApplicationDomain;
   import flash.system.Capabilities;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;
   import flash.ui.Keyboard;
   import flash.utils.Timer;

   /**
    * The F1 menu of the Windows build: volume, window options and keyboard
    * controls. It is added to the game's SWF as a code block of its own and
    * starts itself, so none of the game's classes change. Keys become the same
    * input a touch on the phone gives, which keeps saves, servers and co-op
    * partners unaware of it.
    */
   public class PcMenu extends Sprite
   {
      private static const FIRST:int = int.MAX_VALUE;
      private static const W:Number = 540;
      private static const H:Number = 960;
      private static const PANEL_W:Number = 500;
      private static const PANEL_H:Number = 828;
      private static const CARD_W:Number = 468;

      // The colours of the game's own settings page.
      private static const PAGE:uint = 0xEAEAEA;
      private static const CARD:uint = 0xFAFAFA;
      private static const INK:uint = 0x444444;
      private static const DIM:uint = 0x777777;
      private static const LINE:uint = 0xDCDCDC;
      private static const EMBLEM:uint = 0xECECEC;
      private static const RIBBON:uint = 0x292929;
      private static const TEAL:uint = 0x2DC4B5;
      private static const ORANGE:uint = 0xFD9F1B;

      // id, label, default key
      private static const ACTIONS:Array = [
         ["left", "Flip / Dash Left", Keyboard.LEFT],
         ["right", "Flip / Dash Right", Keyboard.RIGHT],
         ["flip", "Flip Only", Keyboard.SPACE],
         ["skill1", "Skill 1", Keyboard.NUMBER_1],
         ["skill2", "Skill 2", Keyboard.NUMBER_2],
         ["skill3", "Skill 3", Keyboard.NUMBER_3],
         ["auto", "Auto Mode", Keyboard.A],
         ["autoskill", "Auto Skill", Keyboard.S],
         ["back", "Pause / Back", Keyboard.ESCAPE]
      ];

      private static var instance:PcMenu;

      private var win:NativeWindow;
      private var root_:Stage;
      private var options:Object;
      private var keyNames:Object;
      /** Action id -> the battle scene its key went down in. */
      private var held:Object = {};
      private var downKeys:Object = {};
      private var mouseIsDown:Boolean;
      private var wasIgnored:Boolean;

      /** The game's own layout for the shape the window was built with; null when it can not be resized. */
      private var shape:Object;
      private var lastBounds:Rectangle;
      private var settling:Timer;
      /** The scale last given to the game; 0 while the window has its first size. */
      private var fitted:Number = 0;

      private var tab:int;
      /** Draws the whole game larger, and how many times; 0 until the game has begun. */
      private var smoother:*;
      private var drawnAt:int;
      private var waitingFor:String;
      private var panel:Sprite;
      private var drag:Function;

      // Runs when the SWF's code is loaded.
      {
         instance = new PcMenu();
      }

      public function PcMenu()
      {
         super();
         if (instance != null || Capabilities.os.indexOf("Windows") != 0 || !NativeWindow.isSupported) return;
         options = defaults();
         load();
         // Registered before the game's own listeners, so they can be kept from hearing it.
         var app:NativeApplication = NativeApplication.nativeApplication;
         app.addEventListener(Event.DEACTIVATE, onDeactivate, false, FIRST);
         app.addEventListener(Event.ACTIVATE, onActivate, false, FIRST);
         var t:Timer = new Timer(50);
         t.addEventListener(TimerEvent.TIMER, function(e:TimerEvent):void
         {
            var all:Array = app.openedWindows;
            if (all.length == 0 || NativeWindow(all[0]).stage == null) return;
            // At first the stage is as large as the window, until the title bar takes its part.
            if (NativeWindow(all[0]).stage.stageHeight >= NativeWindow(all[0]).height && t.currentCount < 40) return;
            t.stop();
            begin(NativeWindow(all[0]));
         });
         t.start();
      }

      private function begin(w:NativeWindow):void
      {
         win = w;
         root_ = w.stage;
         root_.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown, false, FIRST);
         root_.addEventListener(KeyboardEvent.KEY_UP, onKeyUp, false, FIRST);
         root_.addEventListener(MouseEvent.MOUSE_DOWN, onMouse, false, FIRST);
         root_.addEventListener(MouseEvent.MOUSE_MOVE, onMouse, false, FIRST);
         root_.addEventListener(MouseEvent.MOUSE_UP, onMouse, false, FIRST);
         try { if (win.resizable) allowResizing(); }
         catch (e:Error) { trace("[PcMenu] resizing: " + e); shape = null; }
         root_.addEventListener(Event.RESIZE, function(e:Event):void
         {
            if (shape != null) fitGame();
            if (isOpen) layout();
         });
         root_.addEventListener(Event.ENTER_FRAME, smoothen);
         applyWindow();
         applyMaster(false);
      }

      // ---- options file ----------------------------------------------------

      private static function defaults():Object
      {
         var keys:Object = {};
         for each (var a:Array in ACTIONS) keys[a[0]] = a[2];
         return {master: 1, onTop: false, keepRunning: false, muteAway: false, picture: 4, keyboard: true, keys: keys, window: {}};
      }

      private static function file():File
      {
         return File.applicationStorageDirectory.resolvePath("pc-menu.json");
      }

      private function load():void
      {
         try
         {
            var f:File = file();
            if (!f.exists) return;
            var s:FileStream = new FileStream();
            s.open(f, FileMode.READ);
            var read:Object = JSON.parse(s.readUTFBytes(s.bytesAvailable));
            s.close();
            for (var k:String in options)
            {
               if (k == "keys")
               {
                  for (var id:String in options.keys) if (read.keys && read.keys[id] is Number) options.keys[id] = int(read.keys[id]);
               }
               else if (read[k] != null && typeof read[k] == typeof options[k]) options[k] = read[k];
            }
            options.master = Math.max(0, Math.min(1, options.master));
            if ([1, 2, 4].indexOf(options.picture) < 0) options.picture = 1;
         }
         catch (e:Error) {}
      }

      private function save():void
      {
         try
         {
            var s:FileStream = new FileStream();
            s.open(file(), FileMode.WRITE);
            s.writeUTFBytes(JSON.stringify(options, null, 2));
            s.close();
         }
         catch (e:Error) {}
      }

      // ---- window ----------------------------------------------------------

      private function applyWindow():void
      {
         win.alwaysInFront = options.onTop;
      }

      /**
       * The window may have any size, but it keeps the shape it was built with: every page of the
       * game is laid out for one shape, and a larger window then only shows it larger.
       */
      private function allowResizing():void
      {
         var option:* = type("haxe.ds.Option");
         shape = type("pinball.context.screenSize.ScreenSizeSectionTools").getSizeData(option.Some({left: 0, top: 0, right: 0, bottom: 0}));
         shape.width = root_.stageWidth;
         shape.height = root_.stageHeight;
         win.minSize = new Point(shape.width * 0.4 + frameWidth, shape.height * 0.4 + frameHeight);
         settling = new Timer(250, 1);
         settling.addEventListener(TimerEvent.TIMER_COMPLETE, function(e:TimerEvent):void { settle(); });
         var w:Object = options.window;
         lastBounds = win.bounds;
         if (w.width > 0 && w.height > 0) place(new Rectangle(Number(w.x), Number(w.y), Number(w.width), Number(w.height)));
         win.addEventListener(NativeWindowBoundsEvent.RESIZE, onBounds);
         win.addEventListener(NativeWindowBoundsEvent.MOVE, onBounds);
         root_.addEventListener(Event.ENTER_FRAME, keepLayout);
      }

      private function get frameWidth():Number { return win.width - root_.stageWidth; }

      private function get frameHeight():Number { return win.height - root_.stageHeight; }

      private function onBounds(e:Event):void
      {
         settling.reset();
         settling.start();
      }

      private static function screenArea(near:Rectangle):Rectangle
      {
         var all:Array = Screen.getScreensForRectangle(near);
         return Screen(all.length > 0 ? all[0] : Screen.mainScreen).visibleBounds;
      }

      /** Puts the window in this rectangle, in its own shape and inside the screen. */
      private function place(to:Rectangle):void
      {
         var area:Rectangle = screenArea(to), fw:Number = frameWidth, fh:Number = frameHeight;
         var scale:Number = Math.min((Math.min(to.width, area.width) - fw) / shape.width, (Math.min(to.height, area.height) - fh) / shape.height);
         scale = Math.max(0.4, scale);
         var w:Number = Math.round(shape.width * scale) + fw, h:Number = Math.round(shape.height * scale) + fh;
         var x:Number = Math.max(area.x, Math.min(to.x, area.right - w)), y:Number = Math.max(area.y, Math.min(to.y, area.bottom - h));
         lastBounds = new Rectangle(x, y, w, h);
         if (!lastBounds.equals(win.bounds)) win.bounds = lastBounds;
      }

      /** Once the player lets go of the window's edge: back to its shape, around the size they chose. */
      private function settle():void
      {
         if (win.closed || win.displayState != NativeWindowDisplayState.NORMAL) return;
         var now:Rectangle = win.bounds, old:Rectangle = lastBounds;
         var wide:Boolean = now.width != old.width, high:Boolean = now.height != old.height;
         if (wide || high)
         {
            var to:Rectangle = now.clone();
            // One edge was dragged: the other side follows it. A corner: the largest fit inside.
            if (wide && !high) to.height = 100000;
            if (high && !wide) to.width = 100000;
            var right:Number = now.right, bottom:Number = now.bottom;
            place(to);
            // What was dragged by its left or top keeps its right or bottom where it is.
            if (wide && now.x != old.x && right == old.right) lastBounds.x = right - lastBounds.width;
            if (high && now.y != old.y && bottom == old.bottom) lastBounds.y = bottom - lastBounds.height;
            win.bounds = lastBounds;
         }
         else lastBounds = now;
         options.window = {x: lastBounds.x, y: lastBounds.y, width: lastBounds.width, height: lastBounds.height};
         save();
      }

      /** Shows the game as large as the window allows, in the middle; its layout stays the one it started with. */
      private function fitGame():void
      {
         var w:Number = root_.stageWidth, h:Number = root_.stageHeight;
         if (w < 32 || h < 32 || win.displayState == NativeWindowDisplayState.MINIMIZED) return;
         var k:Number = Math.min(w / shape.width, h / shape.height);
         try
         {
            var size:* = top.screenSize;
            for each (var same:String in ["orientX", "orientY", "scale"]) size[same] = shape[same] * k;
            size.screenWidth = Math.round(shape.screenWidth * k);
            size.screenHeight = Math.round(shape.screenHeight * k);
            size.screenOffsetX = Math.round((w - shape.width * k) / 2 + shape.screenOffsetX * k);
            size.screenOffsetY = Math.round((h - shape.height * k) / 2 + shape.screenOffsetY * k);
            size.safeAreaTopMargin = shape.safeAreaTopMargin;
            size.safeAreaBottomMargin = shape.safeAreaBottomMargin;
            fitted = size.scale;
            // A text field being typed in is placed once, when it opens.
            if (root_.focus is TextField) root_.focus = null;
            top.view.starlingManager.notifyScreenSizeChanged();
         }
         catch (e:Error) {} // the game has not started yet, and will read the size itself
      }

      /** The game measures the window itself when it starts over, and takes a wide one for a phone held sideways. */
      private function keepLayout(e:Event):void
      {
         try
         {
            if (fitted > 0 && top.screenSize.scale != fitted) fitGame();
            var status:* = top.logic.logicStatus;
            if (status.screenHorizontalMargin == shape.orientX / shape.scale && status.screenVerticalMargin == shape.orientY / shape.scale) return;
            status.screenHorizontalMargin = shape.orientX / shape.scale;
            status.screenVerticalMargin = shape.orientY / shape.scale;
            status.safeAreaTopMargin = shape.safeAreaTopMargin;
            status.safeAreaBottomMargin = shape.safeAreaBottomMargin;
         }
         catch (x:Error) {}
      }

      /**
       * The game's images have no smaller versions of themselves and its pixel art isn't smoothed, so shrunk
       * they lose rows of pixels. Drawn at 2 or 4 times the size and shrunk as one picture, they keep them.
       */
      private function smoothen(e:Event):void
      {
         try
         {
            var s:* = type("starling.core.Starling").current;
            if (s == null || !s.contextValid || s.root == null || (drawnAt == 0 && s.stage.numChildren < 2)) return;
            // 4096 is the largest picture the graphics card is asked for.
            var times:int = options.picture;
            while (times > 1 && Math.max(s.viewPort.width, s.viewPort.height) * times > 4096) times /= 2;
            if (s.viewPort.width >= s.stage.stageWidth) times = 1;
            // With the sharp pictures mod, what the game draws into pictures of its own is made as sharp,
            // up to the size the art was made for; else it would be stretched from a small one and blurry.
            var textures:* = type("starling.textures.Texture");
            if (textures.hasOwnProperty("pcMinScale")) textures.pcMinScale = times > 1 ? Math.min(s.contentScaleFactor * times, 1) : 0;
            if (times == drawnAt && (times < 2 || s.root.filter == smoother)) return;
            // The game puts its layers next to the empty root; only together can they be drawn as one.
            while (s.stage.numChildren > 1) s.root.addChild(s.stage.getChildAt(1));
            var old:* = smoother;
            smoother = null;
            if (times == 4) smoother = new Shrinker();
            else if (times == 2)
            {
               smoother = new (type("starling.filters.FragmentFilter"))();
               smoother.resolution = 2;
            }
            s.root.filter = smoother;
            if (old != null) old.dispose();
            drawnAt = times;
         }
         catch (x:Error) { trace("[PcMenu] smoothing: " + x); }
      }

      private function applyMaster(away:Boolean):void
      {
         SoundMixer.soundTransform = new SoundTransform(away && options.muteAway ? 0 : options.master);
      }

      private function onDeactivate(e:Event):void
      {
         releaseAll();
         applyMaster(true);
         wasIgnored = options.keepRunning;
         if (wasIgnored) e.stopImmediatePropagation();
      }

      private function onActivate(e:Event):void
      {
         applyMaster(false);
         // The game never heard that it went away, so it need not hear that it is back.
         if (wasIgnored) e.stopImmediatePropagation();
         wasIgnored = false;
      }

      // ---- the game --------------------------------------------------------

      private static function type(name:String):*
      {
         return ApplicationDomain.currentDomain.getDefinition(name);
      }

      private static function get top():*
      {
         return type("PinballClientMain").top;
      }

      /** The game's sound options, or null until it has loaded them. */
      private static function soundOption():*
      {
         try
         {
            var o:* = top.logic.globalLogic.getApplicationOption();
            return o.getSound() ? o : null;
         }
         catch (e:Error) {}
         return null;
      }

      private static function setVolume(key:String, v:Number, store:Boolean):void
      {
         try
         {
            var o:* = soundOption();
            var s:* = o.getSound();
            var all:Object = {bgmVolume: Number(s.bgmVolume), soundEffectVolume: Number(s.soundEffectVolume), voiceVolume: Number(s.voiceVolume)};
            all[key] = v;
            top.sound.changeGlobalVolume(all.bgmVolume, all.soundEffectVolume, all.voiceVolume);
            if (!store) return;
            o.setSound(all);
            // The game's own options page, when it is the one behind the menu.
            var page:* = top.logic.state;
            if (page is type("pinball.scene.applicationOption.ApplicationOptionScene")) page[key + "Slider"].currentValue = Math.round(v * 10);
         }
         catch (e:Error) { trace("[PcMenu] " + e); }
      }

      private static function battle():*
      {
         try
         {
            var s:* = top.logic.state;
            if (s is type("pinball.scene.battle.BattleScene") && s.viewInputProcessor && s.myBattle) return s;
         }
         catch (e:Error) {}
         return null;
      }

      private static function touch(s:*, phase:String, region:String, right:Boolean):void
      {
         var t:* = new (type("pinball.scene.battle.viewInput.Touch") as Class)(right ? 902 : 901, right ? 810 : 270, 1500);
         var input:* = type("pinball.scene.battle.viewInput.dispatcher.BattleViewInput");
         var kind:* = type("pinball.scene.battle.viewInput.dispatcher.touch.TouchRegionKind");
         s.viewInputDispatcher.instant(input[phase](kind[region], t), {fileName: "PcMenu.as", lineNumber: 0, className: "PcMenu", methodName: "touch"});
      }

      private static function command(s:*, name:String, value:int):void
      {
         s.viewInputProcessor.addBattleUserCommandToBuffer(type("pinball.online.BattleUserCommand")[name](value));
      }

      private function press(id:String):Boolean
      {
         var s:* = battle();
         if (id == "back")
         {
            // The pause menu does not listen to the phone's back button; its first button resumes.
            if (s != null && s.sceneState is type("pinball.dialog.battlePauseMenu.BattlePauseMenu")) s.sceneState.buttonClicked(0);
            else sendBack();
            return true;
         }
         if (s == null || s.get_restoring() || !s.isMainLoop()) return false;
         if (id == "auto")
         {
            if (s.viewInputSettings.get_autoplayButtonMode() != 2) s.battleButttonHandler(1);
            return true;
         }
         if (id == "autoskill")
         {
            if (s.viewInputSettings.get_autoskillButtonMode() != 2) s.battleButttonHandler(2);
            return true;
         }
         if (s.viewInputSettings.canSkipAnnihilatedCutin())
         {
            touch(s, "TouchEnd", "SkipButton", false);
            return true;
         }
         if (!s.viewInputProcessor.hasFlipperProcessorLocked()) return true;
         switch (id)
         {
            case "left":
            case "right":
               touch(s, "TouchBegin", "FlipButtonBoth", id == "right");
               held[id] = s;
               break;
            case "flip":
               command(s, "OperationOfFlipper", 1);
               held[id] = s;
               break;
            default:
               if (s.myBattle.features.skillEnabled) command(s, "TryToInvokeActionSkill", int(id.charAt(5)) - 1);
         }
         return true;
      }

      private function release(id:String):void
      {
         var s:* = held[id];
         if (s == null) return;
         delete held[id];
         if (s != battle()) return;
         if (id == "flip") command(s, "OperationOfFlipper", 2);
         else touch(s, "TouchEnd", "FlipButtonBoth", id == "right");
      }

      private function releaseAll():void
      {
         for each (var a:Array in ACTIONS) guarded(release, a[0]);
         downKeys = {};
      }

      /** What the phone's back button does: the pause menu in a battle, one page back elsewhere. */
      private function sendBack():void
      {
         root_.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, true, 0, Keyboard.BACK));
         root_.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, true, 0, Keyboard.BACK));
      }

      private static function guarded(f:Function, id:String):*
      {
         try { return f(id); }
         catch (e:Error) { trace("[PcMenu] " + id + ": " + e); }
         return false;
      }

      // ---- input -----------------------------------------------------------

      private function get isOpen():Boolean
      {
         return stage != null;
      }

      private function actionOf(key:uint):String
      {
         for each (var a:Array in ACTIONS) if (options.keys[a[0]] == key) return a[0];
         return null;
      }

      private function onKeyDown(e:KeyboardEvent):void
      {
         var key:uint = e.keyCode;
         if (key == Keyboard.BACK) return;
         if (key == Keyboard.F1)
         {
            e.stopImmediatePropagation();
            if (!downKeys[key]) isOpen ? close() : open();
            downKeys[key] = true;
            return;
         }
         if (isOpen)
         {
            e.stopImmediatePropagation();
            e.preventDefault();
            if (waitingFor != null) bind(key);
            else if (key == Keyboard.ESCAPE) close();
            downKeys[key] = true;
            return;
         }
         var typing:TextField = root_.focus as TextField;
         if (typing != null && typing.type == TextFieldType.INPUT) return;
         // Left over from the game's makers: R reloads the result page.
         if (key == Keyboard.R) e.stopImmediatePropagation();
         if (!options.keyboard || e.altKey) return;
         var id:String = actionOf(key);
         if (id == null) return;
         e.stopImmediatePropagation();
         e.preventDefault();
         if (downKeys[key]) return;
         downKeys[key] = true;
         guarded(press, id);
      }

      private function onKeyUp(e:KeyboardEvent):void
      {
         if (e.keyCode == Keyboard.BACK) return;
         var known:Boolean = downKeys[e.keyCode];
         delete downKeys[e.keyCode];
         if (isOpen || known) e.stopImmediatePropagation();
         var id:String = actionOf(e.keyCode);
         if (id != null) guarded(release, id);
      }

      /** While the menu is open the game behind it gets no mouse. */
      private function onMouse(e:MouseEvent):void
      {
         if (e.type == MouseEvent.MOUSE_DOWN) mouseIsDown = true;
         if (e.type == MouseEvent.MOUSE_UP) mouseIsDown = false;
         if (!isOpen) return;
         e.stopImmediatePropagation();
         if (drag == null) return;
         drag(e.type == MouseEvent.MOUSE_UP);
         if (e.type == MouseEvent.MOUSE_UP) drag = null;
      }

      // ---- the menu --------------------------------------------------------

      private function open():void
      {
         releaseAll();
         // The game would otherwise wait for the end of this touch.
         if (mouseIsDown) root_.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, root_.mouseX, root_.mouseY));
         // A battle alone can wait; one with other players can not.
         var s:* = battle();
         try { if (s != null && s.battleGroupKind.index == 0 && s.isMainLoop() && s.isPauseMenuAvailable()) sendBack(); }
         catch (e:Error) {}
         waitingFor = null;
         root_.addChild(this);
         layout();
         draw();
      }

      private function close():void
      {
         drag = null;
         waitingFor = null;
         root_.removeChild(this);
         root_.focus = null;
      }

      private function layout():void
      {
         var scale:Number = Math.min(root_.stageWidth / W, root_.stageHeight / H);
         graphics.clear();
         graphics.beginFill(0, 0.55);
         graphics.drawRect(0, 0, root_.stageWidth, root_.stageHeight);
         graphics.endFill();
         if (panel == null) return;
         panel.scaleX = panel.scaleY = scale;
         panel.x = Math.round((root_.stageWidth - PANEL_W * scale) / 2);
         panel.y = Math.round((root_.stageHeight - PANEL_H * scale) / 2);
      }

      private function draw():void
      {
         // The button just clicked has the keyboard focus and goes away with the old panel;
         // keys sent to it would never reach this menu.
         if (panel != null && root_.focus != null && panel.contains(root_.focus)) root_.focus = null;
         if (panel != null) removeChild(panel);
         panel = new Sprite();
         box(panel.graphics, PAGE, 0, 0, PANEL_W, PANEL_H, 32);
         addChild(panel);
         layout();
         ribbon("PC Options");
         tabButton("General", 16, 0);
         tabButton("Keyboard", 254, 1);
         if (tab == 0) drawGeneral();
         else drawKeys();
      }

      private function show(index:int):void
      {
         tab = index;
         waitingFor = null;
         draw();
      }

      private function drawGeneral():void
      {
         var c:Sprite = card("Sound", 134, 240);
         slider(c, "All", 60, options.master, function(v:Number, done:Boolean):void
         {
            options.master = v;
            applyMaster(false);
            if (done) save();
         });
         var o:* = soundOption(), s:* = o == null ? null : o.getSound();
         var rows:Array = [["BGM", "bgmVolume"], ["SE", "soundEffectVolume"], ["Voice", "voiceVolume"]];
         for (var i:int = 0; i < 3; i++) volume(c, rows[i][0], rows[i][1], 102 + i * 42, s);

         c = card("Window", 390, 320);
         toggle(c, "Always on Top", "Keep the game above other windows.", 58, "onTop", applyWindow);
         toggle(c, "Keep Playing", "Don't pause when the window loses focus.", 122, "keepRunning", null);
         toggle(c, "Mute in Background", "No sound when the window loses focus.", 186, "muteAway", null);
         toggle(c, "Smooth Picture", "Click for 1x, 2x or 4x. 4x is the smoothest.", 250, "picture", null, [1, 2, 4]);
         note(s == null ? "BGM, SE and Voice can be set once the game has loaded." : "F1 opens and closes this menu.", DIM);
         button(panel, "Close", 160, PANEL_H - 72, 180, 52, TEAL, close);
      }

      private function volume(to:Sprite, name:String, key:String, y:Number, s:*):void
      {
         slider(to, name, y, s == null ? -1 : Number(s[key]), function(v:Number, done:Boolean):void { setVolume(key, v, done); });
      }

      private function drawKeys():void
      {
         var c:Sprite = card("Controls", 134, 576);
         toggle(c, "Use Keyboard", "Play battles with the keys below.", 58, "keyboard", releaseAll);
         for (var i:int = 0; i < ACTIONS.length; i++) keyRow(c, ACTIONS[i], 122 + i * 42);
         note(waitingFor == null ? "Click a key to change it." : "Press the new key. Esc cancels, Delete leaves it empty.", waitingFor == null ? DIM : ORANGE);
         button(panel, "Reset Keys", 60, PANEL_H - 72, 180, 52, INK, function():void
         {
            options.keys = defaults().keys;
            waitingFor = null;
            save();
            draw();
         });
         button(panel, "Close", 260, PANEL_H - 72, 180, 52, TEAL, close);
      }

      private function keyRow(to:Sprite, a:Array, y:Number):void
      {
         label(to, a[1], 28, y + 6, 260, 18, INK);
         var waiting:Boolean = waitingFor == a[0];
         button(to, waiting ? "..." : keyName(options.keys[a[0]]), 300, y, 140, 36, waiting ? ORANGE : TEAL, function():void
         {
            waitingFor = waiting ? null : a[0];
            draw();
         });
      }

      private function bind(key:uint):void
      {
         var id:String = waitingFor;
         // Escape is also a key one may want back on "Pause / Back".
         if (key == Keyboard.ESCAPE && id != "back")
         {
            waitingFor = null;
            draw();
            return;
         }
         if (key == Keyboard.DELETE) key = 0;
         else
         {
            var other:String = actionOf(key);
            if (other != null && other != id) options.keys[other] = 0;
         }
         options.keys[id] = key;
         waitingFor = null;
         save();
         draw();
      }

      private function keyName(key:uint):String
      {
         if (key == 0) return "none";
         if (keyNames == null)
         {
            keyNames = {};
            var plain:Object = {ESCAPE: "Esc", CONTROL: "Ctrl", PAGE_UP: "Page Up", PAGE_DOWN: "Page Down", CAPS_LOCK: "Caps Lock", BACKQUOTE: "`", MINUS: "-", EQUAL: "=", LEFTBRACKET: "[", RIGHTBRACKET: "]", BACKSLASH: "\\", SEMICOLON: ";", QUOTE: "'", COMMA: ",", PERIOD: ".", SLASH: "/"};
            var names:Array = ["LEFT", "RIGHT", "UP", "DOWN", "SPACE", "ENTER", "ESCAPE", "SHIFT", "CONTROL", "ALTERNATE", "TAB", "BACKSPACE", "INSERT", "HOME", "END", "PAGE_UP", "PAGE_DOWN", "CAPS_LOCK", "BACKQUOTE", "MINUS", "EQUAL", "LEFTBRACKET", "RIGHTBRACKET", "BACKSLASH", "SEMICOLON", "QUOTE", "COMMA", "PERIOD", "SLASH"];
            for each (var n:String in names) keyNames[Keyboard[n]] = plain[n] || n.charAt(0) + n.substr(1).toLowerCase();
            keyNames[Keyboard.ALTERNATE] = "Alt";
            for (var i:int = 0; i < 10; i++) keyNames[Keyboard.NUMPAD_0 + i] = "Num " + i;
            for (i = 0; i < 12; i++) keyNames[Keyboard.F1 + i] = "F" + (i + 1);
            keyNames[Keyboard.NUMPAD_ADD] = "Num +";
            keyNames[Keyboard.NUMPAD_SUBTRACT] = "Num -";
            keyNames[Keyboard.NUMPAD_MULTIPLY] = "Num *";
            keyNames[Keyboard.NUMPAD_DIVIDE] = "Num /";
            keyNames[Keyboard.NUMPAD_DECIMAL] = "Num .";
         }
         if (keyNames[key]) return keyNames[key];
         return key >= 48 && key <= 90 ? String.fromCharCode(key) : "Key " + key;
      }

      // ---- parts -----------------------------------------------------------

      private static function box(g:Graphics, color:uint, x:Number, y:Number, w:Number, h:Number, round:Number):void
      {
         g.beginFill(color);
         g.drawRoundRect(x, y, w, h, round, round);
         g.endFill();
      }

      /** The game's own font, or null while there is none. */
      private static function gameFont():String
      {
         try { return type("pinball.font.Fonts").get_defaultFont().fontName; }
         catch (e:Error) {}
         return null;
      }

      private static function label(to:Sprite, text:String, x:Number, y:Number, w:Number, size:int, color:uint, align:String = "left"):TextField
      {
         var f:TextField = new TextField();
         var font:String = gameFont();
         f.embedFonts = font != null;
         f.defaultTextFormat = new TextFormat(font || "Segoe UI", size, color, null, null, null, null, null, align);
         f.selectable = false;
         f.mouseEnabled = false;
         f.x = x;
         f.y = y;
         f.width = w;
         f.height = size * 1.7;
         f.text = text;
         to.addChild(f);
         return f;
      }

      private function note(text:String, color:uint):void
      {
         label(panel, text, 16, PANEL_H - 108, CARD_W, 15, color, TextFormatAlign.CENTER);
      }

      /** The page title: a dark checked ribbon with an orange start and an arrow end. */
      private function ribbon(text:String):void
      {
         var r:Sprite = new Sprite();
         var g:Graphics = r.graphics;
         arrow(g, RIBBON, 0, 204);
         g.beginFill(0x333333);
         for (var i:int = 0; i < 20; i++)
         {
            var x:Number = 30 + int(i / 2) * 18, y:Number = i % 2 * 20;
            g.moveTo(x + 9, y);
            g.lineTo(x + 18, y + 10);
            g.lineTo(x + 9, y + 20);
            g.lineTo(x, y + 10);
         }
         g.endFill();
         arrow(g, 0xFFFFFF, 204, 208);
         arrow(g, RIBBON, 208, 218);
         g.beginFill(ORANGE);
         g.moveTo(0, 0);
         g.lineTo(12, 0);
         g.curveTo(22, 20, 12, 40);
         g.lineTo(0, 40);
         g.endFill();
         label(r, text, 28, 4, 170, 20, 0xFFFFFF);
         r.y = 20;
         panel.addChild(r);
      }

      private static function arrow(g:Graphics, color:uint, from:Number, to:Number):void
      {
         g.beginFill(color);
         g.moveTo(from, 0);
         g.lineTo(to, 0);
         g.lineTo(to + 10, 20);
         g.lineTo(to, 40);
         g.lineTo(from, 40);
         if (from > 0) g.lineTo(from + 10, 20);
         g.endFill();
      }

      /** A white card with a centred title, a line below it and the game's flipper emblem at its foot. */
      private function card(title:String, y:Number, h:Number):Sprite
      {
         var c:Sprite = new Sprite();
         box(c.graphics, CARD, 0, 0, CARD_W, h, 24);
         c.filters = [new DropShadowFilter(2, 90, 0, 0.35, 3, 3, 1, 2)];
         var emblem:Shape = new Shape();
         var g:Graphics = emblem.graphics;
         g.beginFill(EMBLEM);
         g.drawCircle(0, 0, 70);
         g.drawCircle(0, 0, 54);
         g.endFill();
         g.beginFill(EMBLEM);
         g.drawCircle(0, 0, 42);
         g.drawCircle(0, -16, 9);
         g.endFill();
         g.beginFill(EMBLEM);
         g.moveTo(-16, -68);
         g.lineTo(0, -86);
         g.lineTo(16, -68);
         g.endFill();
         for (var side:int = -1; side < 2; side += 2)
         {
            g.beginFill(EMBLEM);
            g.moveTo(side * 76, -20);
            g.lineTo(side * 138, -22);
            g.curveTo(side * 150, -12, side * 138, -2);
            g.lineTo(side * 92, 0);
            g.endFill();
         }
         var clip:Shape = new Shape();
         clip.graphics.beginFill(0);
         clip.graphics.drawRect(0, h - 100, CARD_W, 100);
         clip.graphics.endFill();
         emblem.x = CARD_W / 2;
         emblem.y = h;
         emblem.mask = clip;
         c.addChild(emblem);
         c.addChild(clip);
         label(c, title, 0, 10, CARD_W, 21, INK, TextFormatAlign.CENTER);
         c.graphics.beginFill(LINE);
         c.graphics.drawRect(20, 46, CARD_W - 40, 2);
         c.graphics.endFill();
         c.x = 16;
         c.y = y;
         panel.addChild(c);
         return c;
      }

      private function tabButton(text:String, x:Number, index:int):void
      {
         var on:Boolean = tab == index;
         button(panel, text, x, 74, 230, 46, on ? ORANGE : CARD, function():void { show(index); }, on ? 0xFFFFFF : INK);
      }

      private function button(to:Sprite, text:String, x:Number, y:Number, w:Number, h:Number, color:uint, click:Function, ink:uint = 0xFFFFFF):void
      {
         var b:Sprite = new Sprite();
         var face:Sprite = new Sprite();
         var size:int = h < 40 ? 17 : 20;
         // The face shrinks while the button is held, as the game's do; what can be clicked does not.
         b.graphics.beginFill(0, 0);
         b.graphics.drawRect(-w / 2, -h / 2, w, h);
         b.graphics.endFill();
         box(face.graphics, color, -w / 2, -h / 2, w, h, 16);
         label(face, text, -w / 2, -size * 0.8, w, size, ink, TextFormatAlign.CENTER);
         face.filters = [new DropShadowFilter(2, 90, color == CARD ? 0 : color, 0.4, 6, 6, 1, 2)];
         face.mouseEnabled = face.mouseChildren = false;
         b.addChild(face);
         b.x = x + w / 2;
         b.y = y + h / 2;
         b.buttonMode = true;
         b.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent):void { face.scaleX = face.scaleY = 0.95; });
         var back:Function = function(e:MouseEvent):void { face.scaleX = face.scaleY = 1; };
         b.addEventListener(MouseEvent.MOUSE_UP, back);
         b.addEventListener(MouseEvent.ROLL_OUT, back);
         b.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void { click(); });
         to.addChild(b);
      }

      /** A switch; with steps, each click goes to the next of these values. */
      private function toggle(to:Sprite, text:String, about:String, y:Number, key:String, changed:Function, steps:Array = null):void
      {
         const left:Number = 296, wide:Number = 116, high:Number = 48;
         var row:Sprite = new Sprite();
         row.graphics.beginFill(0, 0);
         row.graphics.drawRect(0, 0, left + wide, 56);
         row.graphics.endFill();
         label(row, text, 0, 0, left, 19, INK);
         label(row, about, 0, 28, left, 13, DIM);
         var mark:Sprite = new Sprite();
         mark.x = left;
         mark.y = 4;
         mark.filters = [new DropShadowFilter(2, 90, 0, 0.3, 4, 4, 1, 2)];
         row.addChild(mark);
         var paint:Function = function():void
         {
            var at:int = steps == null ? int(options[key]) : steps.indexOf(options[key]);
            var on:Boolean = at > 0;
            var knob:Number = high / 2 + (wide - high) * at / (steps == null ? 1 : steps.length - 1);
            mark.graphics.clear();
            mark.removeChildren();
            box(mark.graphics, on ? 0xFFAF28 : 0x4D4D4D, 0, 0, wide, high, high);
            box(mark.graphics, on ? ORANGE : INK, 3, 3, wide - 6, high - 6, high - 6);
            mark.graphics.beginFill(CARD);
            mark.graphics.drawCircle(knob, high / 2, high / 2 - 3);
            mark.graphics.endFill();
            if (steps != null) label(mark, options[key] + "x", knob - high / 2, high / 2 - 11, high, 15, INK, TextFormatAlign.CENTER);
            else label(mark, on ? "ON" : "OFF", on ? 10 : high, high / 2 - 9, wide - high - 10, 11, 0xFFFFFF, TextFormatAlign.CENTER);
         };
         paint();
         row.x = 28;
         row.y = y;
         row.buttonMode = true;
         row.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void
         {
            options[key] = steps == null ? !options[key] : steps[(steps.indexOf(options[key]) + 1) % steps.length];
            paint();
            save();
            if (changed != null) changed();
         });
         to.addChild(row);
      }

      /** A value from 0 to 1 in steps of 0.05; below 0 it is shown as not available. */
      private function slider(to:Sprite, text:String, y:Number, value:Number, changed:Function):void
      {
         const left:Number = 132, length:Number = 272;
         var row:Sprite = new Sprite();
         var bar:Sprite = new Sprite();
         label(row, text, 0, 4, 66, 18, INK);
         var shown:TextField = label(row, "", 60, 4, 56, 18, INK, TextFormatAlign.RIGHT);
         var paint:Function = function():void
         {
            var v:Number = Math.max(0, value);
            bar.graphics.clear();
            bar.graphics.beginFill(0, 0);
            bar.graphics.drawRect(-12, 0, length + 24, 38);
            bar.graphics.endFill();
            box(bar.graphics, INK, 0, 16, length, 6, 6);
            if (v > 0) box(bar.graphics, TEAL, 0, 16, length * v, 6, 6);
            bar.graphics.beginFill(TEAL);
            bar.graphics.drawCircle(length * v, 19, 10);
            bar.graphics.endFill();
            shown.text = value < 0 ? "" : Math.round(v * 100) + "%";
         };
         paint();
         bar.x = left;
         row.addChild(bar);
         row.x = 28;
         row.y = y;
         if (value < 0) row.alpha = 0.4;
         else
         {
            bar.buttonMode = true;
            var follow:Function = function(done:Boolean):void
            {
               value = Math.round(Math.max(0, Math.min(1, bar.mouseX / length)) * 20) / 20;
               paint();
               changed(value, done);
            };
            bar.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent):void { drag = follow; });
         }
         to.addChild(row);
      }
   }
}

import flash.geom.Matrix3D;
import flash.geom.Rectangle;
import flash.system.ApplicationDomain;
import starling.filters.FragmentFilter;
import starling.filters.IFilterHelper;
import starling.rendering.Painter;
import starling.textures.Texture;

/**
 * Draws its target at four times the size and halves it twice. Going from 4 to 1 in one step
 * would read only 4 of every 16 pixels. It is in this file because only the last file of an SWF
 * starts by itself, and that has to be the menu.
 */
class Shrinker extends FragmentFilter
{
   private var half:Matrix3D = new Matrix3D();

   public function Shrinker()
   {
      super();
      resolution = 4;
   }

   override public function get numPasses():int { return 2; }

   override public function process(painter:Painter, helper:IFilterHelper, input0:Texture = null, input1:Texture = null, input2:Texture = null, input3:Texture = null):Texture
   {
      var h:* = helper;
      var small:* = h.getTexture(0.5);
      if (small == null) return super.process(painter, helper, input0);
      ApplicationDomain.currentDomain.getDefinition("starling.utils.MatrixUtil")
         .createPerspectiveProjectionMatrix(0, 0, small.root.width * 2, small.root.height * 2, 0, 0, null, half);
      pass(painter, input0, small, half, null);
      // null when this is the last step, which goes straight to the window
      if (h.getTexture() != null) return small;
      var state:* = Object(painter).state;
      state.clipRect = h.clipRect;
      state.projectionMatrix3D.copyFrom(h.projectionMatrix3D);
      pass(painter, small, h.renderTarget, h.projectionMatrix3D, h.targetBounds);
      h.putTexture(small);
      return null;
   }

   private function pass(p:*, from:*, to:*, projection:Matrix3D, bounds:Rectangle):void
   {
      var e:* = effect, v:* = vertexData, i:* = indexData;
      p.state.renderTarget = to;
      p.prepareToDraw();
      p.drawCount += 1;
      from.setupVertexPositions(v, 0, "position", bounds);
      from.setupTextureCoordinates(v);
      e.textureSmoothing = "bilinear";
      e.texture = from;
      e.mvpMatrix3D = projection;
      e.uploadVertexData(v);
      e.uploadIndexData(i);
      e.render(0, i.numTriangles);
   }
}
