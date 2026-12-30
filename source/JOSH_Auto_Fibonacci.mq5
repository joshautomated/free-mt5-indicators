//+------------------------------------------------------------------+
//|  JOSH Auto Fibonacci: the levels on the swing that is running now,|
//|  from where it began to the furthest price since.                 |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/auto-fibonacci"
#property version   "1.00"
#property description "Fibonacci levels that draw themselves on the running swing and move on when a new one begins."
#property indicator_chart_window
#property indicator_plots 0

input group "Swings"
input int  InpSide   = 20;     // Candles on each side of a swing
input group "Levels"
input bool Inp236    = true;   // 23.6
input bool Inp382    = true;   // 38.2
input bool Inp500    = true;   // 50
input bool Inp618    = true;   // 61.8
input bool Inp786    = true;   // 78.6
input bool InpBeyond = false;  // 127.2 and 161.8, beyond the end
input bool InpZone   = true;   // Shade 50 to 61.8
input group "Alerts, when the candle has closed"
input bool InpAlert  = false;  // Price comes into 50 to 61.8
input bool InpPush   = false;  // Also to my phone

const string PRE = "JOSH_AF_"; int way = 0, sx = 0, ex = 0; double sy = 0, ey = 0; datetime told = 0;

color Thin(const color c, const double part)
  {
   uint b = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND), f = (uint)c, r = 0;
   for(int k = 0; k < 24; k += 8) r |= (uint)MathRound(((b >> k) & 255) * (1 - part) + ((f >> k) & 255) * part) << k;
   return (color)r;
  }
void Quiet(const string n) { ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); }
void Level(const double r, const datetime a, const datetime b)
  {
   double y = ey - (ey - sy) * r; bool inner = r >= .5 && r < .7, edge = r == 0 || r == 1; color c = inner ? C'224,170,64' : edge ? C'112,152,232' : Thin(C'112,152,232', .7); string id = PRE + DoubleToString(r, 3);
   ObjectCreate(0, id, OBJ_TREND, 0, a, y, b, y); ObjectSetInteger(0, id, OBJPROP_COLOR, c); ObjectSetInteger(0, id, OBJPROP_WIDTH, edge ? 2 : 1); ObjectSetInteger(0, id, OBJPROP_RAY_RIGHT, true); Quiet(id);
   ObjectCreate(0, id + "t", OBJ_TEXT, 0, b, y); ObjectSetString(0, id + "t", OBJPROP_TEXT, " " + DoubleToString(r * 100, r == 0 || r == .5 || r == 1 ? 0 : 1) + "   " + DoubleToString(y, _Digits)); ObjectSetInteger(0, id + "t", OBJPROP_COLOR, c); ObjectSetInteger(0, id + "t", OBJPROP_FONTSIZE, 9); ObjectSetInteger(0, id + "t", OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER); Quiet(id + "t");
  }
int  OnInit() { if(InpSide < 1) return INIT_PARAMETERS_INCORRECT; IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Auto Fibonacci"); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { ObjectsDeleteAll(0, PRE); }
int  OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   if(total < 2 * InpSide + 3) return 0; if(prev == 0) { way = 0; sx = ex = 0; sy = ey = 0; }
   // candle by candle, always the one that has just closed
   for(int i = MathMax(prev == 0 ? MathMax(2 * InpSide, total - 5000) : prev - 1, 2 * InpSide); i < total - 1; i++)
     {
      int m = i - InpSide; bool top = true, bottom = true;
      for(int k = 1; k <= InpSide && (top || bottom); k++) { if(high[m - k] > high[m] || high[m + k] >= high[m]) top = false; if(low[m - k] < low[m] || low[m + k] <= low[m]) bottom = false; }
      int turn = 0;
      if(way == 0) { if(top) { turn = -1; ex = m; ey = high[m]; } else if(bottom) { turn = 1; ex = m; ey = low[m]; } }
      else if(way > 0) { if(high[i] >= ey) { ey = high[i]; ex = i; } if(close[i] < sy || (bottom && m > ex)) turn = -1; }
      else { if(low[i] <= ey) { ey = low[i]; ex = i; } if(close[i] > sy || (top && m > ex)) turn = 1; }
      if(turn != 0) { way = turn; sx = ex; sy = ey; for(int q = sx; q <= i; q++) if(way > 0 ? high[q] >= ey : low[q] <= ey) { ey = way > 0 ? high[q] : low[q]; ex = q; } }
     }
   if(way == 0 || ey == sy) return total;
   // the candle that is running may carry the end further, for the drawing only
   int n = total - 1; double ky = ey; int kx = ex; if(way > 0 ? high[n] > ey : low[n] < ey) { ey = way > 0 ? high[n] : low[n]; ex = n; }
   static string was = ""; string now = DoubleToString(sy, _Digits) + DoubleToString(ey, _Digits) + (string)time[n];
   if(now != was)
     {
      was = now; ObjectsDeleteAll(0, PRE); datetime a = time[sx], b = time[n] + 3 * PeriodSeconds(_Period); double leg = ey - sy;
      if(InpZone) { string z = PRE + "zone"; ObjectCreate(0, z, OBJ_RECTANGLE, 0, a, ey - leg * .5, b, ey - leg * .618); ObjectSetInteger(0, z, OBJPROP_COLOR, Thin(C'224,170,64', .18)); ObjectSetInteger(0, z, OBJPROP_FILL, true); ObjectSetInteger(0, z, OBJPROP_BACK, true); Quiet(z); }
      string p = PRE + "path"; ObjectCreate(0, p, OBJ_TREND, 0, a, sy, time[ex], ey); ObjectSetInteger(0, p, OBJPROP_COLOR, C'128,142,170'); ObjectSetInteger(0, p, OBJPROP_STYLE, STYLE_DASH); ObjectSetInteger(0, p, OBJPROP_RAY_RIGHT, false); Quiet(p);
      Level(0, a, b); if(Inp236) Level(.236, a, b); if(Inp382) Level(.382, a, b); if(Inp500) Level(.5, a, b); if(Inp618) Level(.618, a, b); if(Inp786) Level(.786, a, b); Level(1, a, b); if(InpBeyond) { Level(-.272, a, b); Level(-.618, a, b); }
      ChartRedraw();
     }
   int c = total - 2; double hi = MathMax(ey - (ey - sy) * .5, ey - (ey - sy) * .618), lo = MathMin(ey - (ey - sy) * .5, ey - (ey - sy) * .618);
   if(prev > 0 && told != time[c] && close[c] <= hi && close[c] >= lo && (close[c - 1] > hi || close[c - 1] < lo)) { told = time[c]; string m = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + ": price came into 50 to 61.8 of the running swing"; if(InpAlert) Alert(m); if(InpPush) SendNotification(m); }
   ey = ky; ex = kx; return total;
  }
//+------------------------------------------------------------------+
