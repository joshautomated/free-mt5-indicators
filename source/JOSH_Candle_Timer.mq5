//+------------------------------------------------------------------+
//|  JOSH Candle Timer: how long until this candle closes, the spread |
//|  beside it, and the candles of four more timeframes.              |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/candle-timer"
#property version   "1.00"
#property description "Time left in this candle and the spread, beside the price. Four more timeframes in a corner."
#property indicator_chart_window
#property indicator_plots 0

input group "Beside the price"
input bool             InpBeside = true;             // Time left, beside the price
input bool             InpSpread = true;             // Spread, beside it
input int              InpSize   = 12;               // Size of the letters
input group "Table"
input bool             InpTable  = true;             // Show the table
input ENUM_BASE_CORNER InpCorner = CORNER_LEFT_LOWER; // Corner
input ENUM_TIMEFRAMES  InpTf1    = PERIOD_M15;       // First timeframe
input ENUM_TIMEFRAMES  InpTf2    = PERIOD_H1;        // Second timeframe
input ENUM_TIMEFRAMES  InpTf3    = PERIOD_H4;        // Third timeframe
input ENUM_TIMEFRAMES  InpTf4    = PERIOD_D1;        // Fourth timeframe
input group "Alert"
input int              InpWarn   = 0;                // Seconds before the close (0 = no alert)
input bool             InpPush   = false;            // Also to my phone

const string PRE = "JOSH_CT_";
datetime warned = 0;

color Ink()  { uint c = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND); return ((c & 255) * 30 + ((c >> 8) & 255) * 59 + ((c >> 16) & 255) * 11 > 12800) ? C'52,64,86' : C'205,217,238'; }
int   Px(const int v) { int dpi = (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI); return (int)MathRound(v * (dpi > 0 ? dpi : 96) / 96.0); } // on a screen set to 150% the distances grow with the letters
int   Top(const bool right) { return Px(right ? 46 : ChartGetInteger(0, CHART_SHOW_ONE_CLICK) ? 104 : 28); } // under the chart's title, the one-click buttons or a robot's name
string Two(const long v) { return (v < 10 ? "0" : "") + IntegerToString(v); }
string Clock(long s)
  {
   if(s < 0) return "closed";
   long d = s / 86400, h = s % 86400 / 3600, m = s % 3600 / 60;
   return (d > 0 ? IntegerToString(d) + "d " : "") + (d > 0 || h > 0 ? Two(h) + ":" : "") + Two(m) + ":" + Two(s % 60);
  }
// The end of the candle that is running now, by the broker's clock. A month has no fixed length.
long Left(const ENUM_TIMEFRAMES tf)
  {
   datetime from = iTime(_Symbol, tf, 0), now = TimeTradeServer(); if(from == 0) return -1;
   datetime to = from + PeriodSeconds(tf);
   if(tf == PERIOD_MN1) { MqlDateTime t; TimeToStruct(from, t); t.mon++; if(t.mon > 12) { t.mon = 1; t.year++; } t.day = 1; to = StructToTime(t); }
   return (long)(to - now);
  }
string Name(const ENUM_TIMEFRAMES tf) { string s = EnumToString(tf == PERIOD_CURRENT ? _Period : tf); StringReplace(s, "PERIOD_", ""); return s; }
string Spread()
  {
   double s = (SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID)), pip = _Point * ((_Digits == 3 || _Digits == 5) ? 10 : 1);
   bool fx = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_CALC_MODE) == SYMBOL_CALC_MODE_FOREX && _Digits >= 3 && StringFind(_Symbol, "XA") < 0;
   return fx ? DoubleToString(s / pip, 1) + " pips" : DoubleToString(s, _Digits);
  }
void Label(const string id, const string text, const int x, const int y, const color c, const int size)
  {
   string n = PRE + id; bool right = InpCorner == CORNER_RIGHT_LOWER || InpCorner == CORNER_RIGHT_UPPER, low = InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER;
   if(ObjectFind(0, n) < 0)
     {
      ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0); ObjectSetInteger(0, n, OBJPROP_CORNER, InpCorner); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); ObjectSetString(0, n, OBJPROP_FONT, "Consolas");
      ObjectSetInteger(0, n, OBJPROP_ANCHOR, right ? (low ? ANCHOR_RIGHT_LOWER : ANCHOR_RIGHT_UPPER) : (low ? ANCHOR_LEFT_LOWER : ANCHOR_LEFT_UPPER));
     }
   ObjectSetInteger(0, n, OBJPROP_XDISTANCE, x); ObjectSetInteger(0, n, OBJPROP_YDISTANCE, y); ObjectSetInteger(0, n, OBJPROP_COLOR, c); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, size); ObjectSetString(0, n, OBJPROP_TEXT, text);
  }
void Draw()
  {
   long left = Left(_Period), full = PeriodSeconds(_Period); color ink = Ink(), amber = ink == C'52,64,86' ? C'178,108,8' : C'224,160,48';
   if(InpBeside)
     {
      string n = PRE + "now", t = "   " + Clock(left) + (InpSpread ? "   spread " + Spread() : "");
      if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_TEXT, 0, 0, 0); ObjectSetInteger(0, n, OBJPROP_ANCHOR, ANCHOR_LEFT); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); ObjectSetString(0, n, OBJPROP_FONT, "Consolas"); }
      ObjectMove(0, n, 0, iTime(_Symbol, _Period, 0), iClose(_Symbol, _Period, 0));
      ObjectSetString(0, n, OBJPROP_TEXT, t); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, InpSize); ObjectSetInteger(0, n, OBJPROP_COLOR, left >= 0 && left <= full / 10 ? amber : ink);
     }
   if(InpTable)
     {
      ENUM_TIMEFRAMES tf[4]; tf[0] = InpTf1; tf[1] = InpTf2; tf[2] = InpTf3; tf[3] = InpTf4; int row = 0; bool low = InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER;
      for(int k = 0; k < 4; k++)
        {
         int i = low ? 3 - k : k; if(PeriodSeconds(tf[i]) <= full) { ObjectDelete(0, PRE + "t" + (string)i); continue; }
         long s = Left(tf[i]); Label("t" + (string)i, StringFormat("%-4s%12s", Name(tf[i]), Clock(s)), Px(12), (low ? Px(12) : Top(InpCorner == CORNER_RIGHT_UPPER)) + Px(20 * row++), s >= 0 && s <= PeriodSeconds(tf[i]) / 10 ? amber : ink, 10);
        }
     }
   datetime bar = iTime(_Symbol, _Period, 0);
   if(InpWarn > 0 && left >= 0 && left <= InpWarn && warned != bar) { warned = bar; string m = _Symbol + " " + Name(_Period) + ": the candle closes in " + Clock(left); Alert(m); if(InpPush) SendNotification(m); }
   ChartRedraw();
  }
int  OnInit() { IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Candle Timer"); EventSetTimer(1); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { EventKillTimer(); ObjectsDeleteAll(0, PRE); }
void OnTimer() { Draw(); }
int  OnCalculate(const int rates_total, const int prev_calculated, const int begin, const double &price[]) { Draw(); return rates_total; }
//+------------------------------------------------------------------+
