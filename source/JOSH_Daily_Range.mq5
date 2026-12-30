//+------------------------------------------------------------------+
//|  JOSH Daily Range: how far a day usually goes, how much of it     |
//|  today has used, and the two prices where it would be used up.    |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/average-daily-range"
#property version   "1.00"
#property description "Average daily range (ADR): the usual day, today so far, what is left, and lines where today would reach the average."
#property indicator_chart_window
#property indicator_plots 0

input group "Range"
input int              InpDays   = 14;                 // Finished days in the average
input bool             InpLines  = true;               // Lines where today would reach it
input bool             InpSun    = true;               // Leave a short Sunday candle out
input group "Look"
input ENUM_BASE_CORNER InpCorner = CORNER_RIGHT_UPPER; // Corner of the table
input bool             InpPlate  = true;               // A plate behind the words
input group "Alert"
input bool             InpAlert  = false;              // Today has moved as far as an average day
input bool             InpPush   = false;              // Also to my phone

const string PRE = "JOSH_DR_"; datetime told = 0; bool ready = false;

color  Ink()  { uint c = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND); return ((c & 255) * 30 + ((c >> 8) & 255) * 59 + ((c >> 16) & 255) * 11 > 12800) ? C'52,64,86' : C'205,217,238'; }
int   Px(const int v) { int dpi = (int)TerminalInfoInteger(TERMINAL_SCREEN_DPI); return (int)MathRound(v * (dpi > 0 ? dpi : 96) / 96.0); } // on a screen set to 150% the distances grow with the letters
int   Top(const bool right) { return Px(right ? 46 : ChartGetInteger(0, CHART_SHOW_ONE_CLICK) ? 104 : 28); } // under the chart's title, the one-click buttons or a robot's name
string Size(const double x)
  {
   bool fx = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_CALC_MODE) == SYMBOL_CALC_MODE_FOREX && _Digits >= 3 && StringFind(_Symbol, "XA") < 0;
   return fx ? DoubleToString(x / (_Point * ((_Digits == 3 || _Digits == 5) ? 10 : 1)), 1) + " pips" : DoubleToString(x, _Digits);
  }
void Row(const int r, const string name, const string value, const color c)
  {
   string n = PRE + "r" + (string)r; bool right = InpCorner == CORNER_RIGHT_LOWER || InpCorner == CORNER_RIGHT_UPPER, low = InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER;
   if(ObjectFind(0, n) < 0)
     {
      ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0); ObjectSetInteger(0, n, OBJPROP_CORNER, InpCorner); ObjectSetInteger(0, n, OBJPROP_ANCHOR, right ? (low ? ANCHOR_RIGHT_LOWER : ANCHOR_RIGHT_UPPER) : (low ? ANCHOR_LEFT_LOWER : ANCHOR_LEFT_UPPER));
      ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); ObjectSetString(0, n, OBJPROP_FONT, "Consolas"); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, 10); ObjectSetInteger(0, n, OBJPROP_XDISTANCE, Px(12));
     }
   ObjectSetInteger(0, n, OBJPROP_YDISTANCE, low ? Px(12 + 20 * (3 - r)) : Top(right) + Px(20 * r)); ObjectSetString(0, n, OBJPROP_TEXT, StringFormat("%-18s%14s", name, value)); ObjectSetInteger(0, n, OBJPROP_COLOR, c);
  }
// A plate in the chart's own colour behind the four rows, so that candles under them do not disturb.
void Plate(const color c)
  {
   string n = PRE + "plate"; bool right = InpCorner == CORNER_RIGHT_LOWER || InpCorner == CORNER_RIGHT_UPPER, low = InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER; uint w = 0, h = 0; string z = ""; StringInit(z, 32, '0'); TextSetFont("Consolas", -100); TextGetSize(z, w, h); int wide = (int)w + Px(12), high = Px(90);
   if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_RECTANGLE_LABEL, 0, 0, 0); ObjectSetInteger(0, n, OBJPROP_CORNER, InpCorner); ObjectSetInteger(0, n, OBJPROP_BORDER_TYPE, BORDER_FLAT); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); }
   ObjectSetInteger(0, n, OBJPROP_XSIZE, wide); ObjectSetInteger(0, n, OBJPROP_YSIZE, high); ObjectSetInteger(0, n, OBJPROP_XDISTANCE, right ? Px(6) + wide : Px(6)); ObjectSetInteger(0, n, OBJPROP_YDISTANCE, low ? Px(7) + high : Top(right) - Px(6)); ObjectSetInteger(0, n, OBJPROP_BGCOLOR, (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND)); ObjectSetInteger(0, n, OBJPROP_COLOR, c);
  }
void Line(const string id, const datetime a, const datetime b, const double y, const string name)
  {
   string n = PRE + id; color c = C'224,170,64';
   if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_TREND, 0, a, y, b, y); ObjectSetInteger(0, n, OBJPROP_STYLE, STYLE_DASH); ObjectSetInteger(0, n, OBJPROP_RAY_RIGHT, true); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); ObjectSetInteger(0, n, OBJPROP_COLOR, c);
                              ObjectCreate(0, n + "t", OBJ_TEXT, 0, b, y); ObjectSetInteger(0, n + "t", OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER); ObjectSetInteger(0, n + "t", OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n + "t", OBJPROP_HIDDEN, true); ObjectSetInteger(0, n + "t", OBJPROP_COLOR, c); ObjectSetInteger(0, n + "t", OBJPROP_FONTSIZE, 9); }
   ObjectMove(0, n, 0, a, y); ObjectMove(0, n, 1, b, y); ObjectMove(0, n + "t", 0, b, y); ObjectSetString(0, n + "t", OBJPROP_TEXT, " " + name + "  " + DoubleToString(y, _Digits));
  }
bool Draw()
  {
   MqlRates d[]; ArraySetAsSeries(d, true); int have = CopyRates(_Symbol, PERIOD_D1, 0, InpDays + InpDays / 5 + 8, d); if(have < 3) return false;
   double sum = 0; int n = 0; for(int i = 1; i < have && n < InpDays; i++) { MqlDateTime w; TimeToStruct(d[i].time, w); if(InpSun && w.day_of_week == 0) continue; sum += d[i].high - d[i].low; n++; } if(n == 0 || sum <= 0) return false;
   double adr = sum / n, today = d[0].high - d[0].low, used = today / adr * 100; color ink = Ink(), amber = ink == C'52,64,86' ? C'178,108,8' : C'224,160,48';
   if(InpPlate) Plate(ink == C'52,64,86' ? C'196,206,222' : C'44,58,88'); Row(0, "Average day (" + (string)n + ")", Size(adr), ink); Row(1, "Today so far", Size(today), ink); Row(2, "Used", DoubleToString(used, 0) + "%", used >= 100 ? amber : ink); Row(3, "Left", Size(MathMax(0, adr - today)), used >= 100 ? amber : ink);
   if(InpLines && PeriodSeconds(_Period) < 86400) { datetime b = iTime(_Symbol, _Period, 0) + 2 * PeriodSeconds(_Period); Line("hi", d[0].time, b, d[0].low + adr, "ADR high"); Line("lo", d[0].time, b, d[0].high - adr, "ADR low"); }
   if(used >= 100 && told != d[0].time) { bool first = told == 0; told = d[0].time; if(!first || ready) { string m = _Symbol + ": today has moved as far as an average day (" + Size(adr) + ")"; if(InpAlert) Alert(m); if(InpPush) SendNotification(m); } }
   ready = true; ChartRedraw(); return true;
  }
int  OnInit() { if(InpDays < 1) return INIT_PARAMETERS_INCORRECT; IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Daily Range"); EventSetTimer(2); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { EventKillTimer(); ObjectsDeleteAll(0, PRE); }
void OnTimer() { if(ready || Draw()) EventKillTimer(); } // the daily candles can come a moment after the chart
int  OnCalculate(const int total, const int prev, const int begin, const double &price[]) { Draw(); return total; }
//+------------------------------------------------------------------+
