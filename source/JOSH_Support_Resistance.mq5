//+------------------------------------------------------------------+
//|  JOSH Support and Resistance: the prices where the market has     |
//|  turned again and again, as zones, with the number of turns.      |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/support-resistance"
#property version   "1.00"
#property description "Zones where price turned three times or more, nearest first, with the number of turns. Closed candles only."
#property indicator_chart_window
#property indicator_plots 0

input group "Zones"
input int    InpSide  = 8;     // Candles on each side of a turn
input int    InpLeast = 3;     // Turns, at least
input int    InpMost  = 3;     // Zones above and below the price, at most
input int    InpBack  = 2000;  // Forget a zone after so many candles without a turn
input double InpTall  = 0.8;   // Height of a zone, in average candles
input group "Alert, when the candle has closed"
input bool   InpAlert = false; // Price comes into a zone
input bool   InpPush  = false; // Also to my phone

const string PRE = "JOSH_SR_";
struct Zone { double mid; datetime first; int last; int turns; };
Zone zones[]; int count = 0; datetime told = 0;

color Thin(const color c, const double part)
  {
   uint b = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND), f = (uint)c, r = 0;
   for(int k = 0; k < 24; k += 8) r |= (uint)MathRound(((b >> k) & 255) * (1 - part) + ((f >> k) & 255) * part) << k;
   return (color)r;
  }
// A turn joins the nearest zone within reach, or starts one of its own.
void Turn(const double price, const datetime at, const int bar, const double range)
  {
   int best = -1; double off = range * InpTall / 2;
   for(int i = 0; i < count; i++) { double d = MathAbs(zones[i].mid - price); if(d <= off) { off = d; best = i; } }
   if(best >= 0) { zones[best].mid = (zones[best].mid * zones[best].turns + price) / (zones[best].turns + 1); zones[best].turns++; zones[best].last = bar; return; }
   if(count >= 400) { for(int i = 1; i < count; i++) zones[i - 1] = zones[i]; count--; }
   ArrayResize(zones, count + 1, 400); zones[count].mid = price; zones[count].first = at; zones[count].last = bar; zones[count].turns = 1; count++;
  }
int  OnInit() { if(InpSide < 1 || InpLeast < 1 || InpMost < 1 || InpTall <= 0) return INIT_PARAMETERS_INCORRECT; count = 0; IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Support and Resistance"); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { ObjectsDeleteAll(0, PRE); }
int  OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   static double atr[]; ArrayResize(atr, total, 5000); int len = 100; if(total < len + 2 * InpSide + 2) return 0;
   int from = MathMax(1, prev - 1); if(prev == 0) { count = 0; atr[0] = high[0] - low[0]; }
   for(int i = from; i < total; i++)
     {
      double tr = MathMax(high[i], close[i - 1]) - MathMin(low[i], close[i - 1]); atr[i] = i < len ? (atr[i - 1] * i + tr) / (i + 1) : (atr[i - 1] * (len - 1) + tr) / len;
      // the candle before this one has closed: is the candle InpSide earlier a turn?
      if(i < prev || i < 2 * InpSide + 1) continue;
      int m = i - 1 - InpSide; if(m < InpSide || total - m > 20000) continue; bool top = true, bottom = true;
      for(int k = 1; k <= InpSide && (top || bottom); k++) { if(high[m - k] > high[m] || high[m + k] >= high[m]) top = false; if(low[m - k] < low[m] || low[m + k] <= low[m]) bottom = false; }
      if(top) Turn(high[m], time[m], i, atr[i - 1]);
      if(bottom) Turn(low[m], time[m], i, atr[i - 1]);
     }
   static datetime shown = 0; if(prev > 0 && shown == time[total - 1]) return total; shown = time[total - 1]; // drawn once a candle
   ObjectsDeleteAll(0, PRE); int c = total - 2; double reach = atr[c] * InpTall / 2, px = close[c]; bool into = false; string where = "";
   for(int side = 1; side >= -1; side -= 2)
     {
      double at = px;
      for(int n = 0; n < InpMost; n++)
        {
         int next = -1;
         for(int i = 0; i < count; i++) { if((side > 0 ? zones[i].mid > at : zones[i].mid < at) && zones[i].turns >= InpLeast && zones[i].last > total - InpBack && (next < 0 || MathAbs(zones[i].mid - px) < MathAbs(zones[next].mid - px))) next = i; }
         if(next < 0) break;
         color ink = side > 0 ? C'222,92,88' : C'56,180,139'; double z = zones[next].mid; string id = PRE + (side > 0 ? "R" : "S") + (string)n; datetime end = time[total - 1] + 6 * PeriodSeconds(_Period);
         ObjectCreate(0, id, OBJ_RECTANGLE, 0, zones[next].first, z + reach, end, z - reach); ObjectSetInteger(0, id, OBJPROP_COLOR, Thin(ink, .2)); ObjectSetInteger(0, id, OBJPROP_FILL, true); ObjectSetInteger(0, id, OBJPROP_BACK, true);
         ObjectCreate(0, id + "l", OBJ_TREND, 0, zones[next].first, z, end, z); ObjectSetInteger(0, id + "l", OBJPROP_COLOR, Thin(ink, .7)); ObjectSetInteger(0, id + "l", OBJPROP_RAY_RIGHT, true); ObjectSetInteger(0, id + "l", OBJPROP_STYLE, STYLE_DOT);
         ObjectCreate(0, id + "t", OBJ_TEXT, 0, end, z); ObjectSetInteger(0, id + "t", OBJPROP_ANCHOR, ANCHOR_LEFT); ObjectSetInteger(0, id + "t", OBJPROP_COLOR, ink); ObjectSetInteger(0, id + "t", OBJPROP_FONTSIZE, 9); ObjectSetString(0, id + "t", OBJPROP_TEXT, " " + (string)zones[next].turns + " turns  " + DoubleToString(z, _Digits));
         string parts[3]; parts[0] = id; parts[1] = id + "l"; parts[2] = id + "t"; for(int q = 0; q < 3; q++) { ObjectSetInteger(0, parts[q], OBJPROP_SELECTABLE, false); ObjectSetInteger(0, parts[q], OBJPROP_HIDDEN, true); }
         if(MathAbs(px - z) <= reach && MathAbs(close[c - 1] - z) > reach) { into = true; where = DoubleToString(z, _Digits) + ", " + (string)zones[next].turns + " turns"; }
         at = z + side * 2 * reach;
        }
     }
   if(prev > 0 && into && told != time[c]) { told = time[c]; string m = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + ": price came into the zone at " + where; if(InpAlert) Alert(m); if(InpPush) SendNotification(m); }
   ChartRedraw(); return total;
  }
//+------------------------------------------------------------------+
