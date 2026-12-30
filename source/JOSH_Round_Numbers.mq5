//+------------------------------------------------------------------+
//|  JOSH Round Numbers: lines at the round prices around the market. |
//|  The distance between them follows the size of an average day.    |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/round-numbers"
#property version   "1.00"
#property description "Round prices around the market, on any symbol. The step sets itself from an average day, or you choose it."
#property indicator_chart_window
#property indicator_plots 0

input group "Numbers"
input double InpStep  = 0;              // Distance (0 = automatic)
input int    InpEach  = 4;              // Lines above and below
input group "Look"
input bool   InpNames = true;           // Write the number on the line
input color  InpBig   = C'224,170,64';  // Every second number
input color  InpSmall = C'118,134,166'; // The numbers between
input group "Alert"
input bool   InpAlert = false;          // Price crosses a round number
input bool   InpPush  = false;          // Also to my phone

const string PRE = "JOSH_RN_"; double step = 0, was = 0; long mid = 0; bool ready = false;

// Half an average day, taken to the nearest 1, 5, 10, 50, 100 and so on. Finished days only.
double Auto()
  {
   MqlRates d[]; ArraySetAsSeries(d, true); int have = CopyRates(_Symbol, PERIOD_D1, 1, 14, d); if(have < 2) return 0;
   double sum = 0; for(int i = 0; i < have; i++) sum += d[i].high - d[i].low; double x = sum / have / 2; if(x <= 0) return 0;
   double p = MathPow(10, MathFloor(MathLog10(x))), r = x / p; return r < MathSqrt(5) ? p : r < MathSqrt(50) ? 5 * p : 10 * p;
  }
string Written(const double x) { return MathAbs(x - MathRound(x)) < 1e-9 ? DoubleToString(x, 0) : DoubleToString(x, _Digits); }
bool Draw()
  {
   if(step <= 0) step = InpStep > 0 ? InpStep : Auto(); if(step <= 0) return false;
   double px = iClose(_Symbol, _Period, 0); if(px <= 0) return false; long now = (long)MathRound(px / step); datetime t = iTime(_Symbol, _Period, 0) + 2 * PeriodSeconds(_Period);
   if(now != mid || !ready)
     {
      mid = now; ObjectsDeleteAll(0, PRE);
      for(long k = now - InpEach; k <= now + InpEach; k++)
        {
         if(k <= 0) continue; double y = NormalizeDouble(k * step, _Digits); bool big = k % 2 == 0; string n = PRE + IntegerToString(k);
         ObjectCreate(0, n, OBJ_HLINE, 0, 0, y); ObjectSetInteger(0, n, OBJPROP_COLOR, big ? InpBig : InpSmall); ObjectSetInteger(0, n, OBJPROP_STYLE, big ? STYLE_SOLID : STYLE_DOT); ObjectSetInteger(0, n, OBJPROP_BACK, true); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true);
         if(InpNames) { ObjectCreate(0, n + "t", OBJ_TEXT, 0, t, y); ObjectSetString(0, n + "t", OBJPROP_TEXT, " " + Written(y)); ObjectSetInteger(0, n + "t", OBJPROP_COLOR, big ? InpBig : InpSmall); ObjectSetInteger(0, n + "t", OBJPROP_FONTSIZE, big ? 10 : 9); ObjectSetInteger(0, n + "t", OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER); ObjectSetInteger(0, n + "t", OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n + "t", OBJPROP_HIDDEN, true); }
        }
     }
   else if(InpNames) for(long k = now - InpEach; k <= now + InpEach; k++) if(k > 0) ObjectSetInteger(0, PRE + IntegerToString(k) + "t", OBJPROP_TIME, t);
   if(ready && was > 0 && MathFloor(px / step) != MathFloor(was / step))
     { double y = MathMax(MathFloor(px / step), MathFloor(was / step)) * step; string m = _Symbol + ": price crossed " + Written(y); if(InpAlert) Alert(m); if(InpPush) SendNotification(m); }
   was = px; ready = true; ChartRedraw(); return true;
  }
int  OnInit() { IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Round Numbers"); EventSetTimer(2); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { EventKillTimer(); ObjectsDeleteAll(0, PRE); }
void OnTimer() { if(ready || Draw()) EventKillTimer(); }
int  OnCalculate(const int total, const int prev, const int begin, const double &price[]) { Draw(); return total; }
//+------------------------------------------------------------------+
