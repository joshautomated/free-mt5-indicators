//+------------------------------------------------------------------+
//|  JOSH Supertrend: the line that follows price at a distance of so |
//|  many average candles and changes sides when a candle closes      |
//|  beyond it. Same values as TradingView's Supertrend.              |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/supertrend"
#property version   "1.00"
#property description "Supertrend with Wilder's average range, as on TradingView. Turns and alerts only when a candle has closed."
#property indicator_chart_window
#property indicator_buffers 8
#property indicator_plots   6
#property indicator_label1  "Between price and line"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  C'16,48,40',C'58,26,28'
#property indicator_label2  "Up"
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'56,180,139'
#property indicator_width2  2
#property indicator_label3  "Down"
#property indicator_type3   DRAW_LINE
#property indicator_color3  C'222,92,88'
#property indicator_width3  2
#property indicator_label4  "Turns up"
#property indicator_type4   DRAW_ARROW
#property indicator_color4  C'56,180,139'
#property indicator_width4  2
#property indicator_label5  "Turns down"
#property indicator_type5   DRAW_ARROW
#property indicator_color5  C'222,92,88'
#property indicator_width5  2
#property indicator_label6  "Direction"
#property indicator_type6   DRAW_NONE

input group "Supertrend"
input int    InpPeriod = 10;       // Candles in the average range (ATR)
input double InpTimes  = 3.0;      // Distance, in average ranges
input group "Alerts, when the candle has closed"
input bool   InpAlert  = false;    // On the screen
input bool   InpPush   = false;    // To my phone

double fa[], fb[], up[], dn[], tu[], td[], dir[], atr[];
datetime told = 0;

// A colour laid thinly over the chart's own background, light or dark.
color Thin(const color c, const double part)
  {
   uint b = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND), f = (uint)c, r = 0;
   for(int k = 0; k < 24; k += 8) r |= (uint)MathRound(((b >> k) & 255) * (1 - part) + ((f >> k) & 255) * part) << k;
   return (color)r;
  }

int OnInit()
  {
   if(InpPeriod < 1 || InpTimes <= 0) return INIT_PARAMETERS_INCORRECT;
   SetIndexBuffer(0, fa); SetIndexBuffer(1, fb); SetIndexBuffer(2, up); SetIndexBuffer(3, dn); SetIndexBuffer(4, tu); SetIndexBuffer(5, td); SetIndexBuffer(6, dir); SetIndexBuffer(7, atr, INDICATOR_CALCULATIONS);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, 0, Thin(C'56,180,139', .2)); PlotIndexSetInteger(0, PLOT_LINE_COLOR, 1, Thin(C'222,92,88', .2)); PlotIndexSetInteger(0, PLOT_SHOW_DATA, false); PlotIndexSetInteger(3, PLOT_ARROW, 233); PlotIndexSetInteger(4, PLOT_ARROW, 234); PlotIndexSetInteger(3, PLOT_ARROW_SHIFT, 14); PlotIndexSetInteger(4, PLOT_ARROW_SHIFT, -14);
   for(int i = 0; i < 6; i++) PlotIndexSetDouble(i, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, InpPeriod); IndicatorSetInteger(INDICATOR_DIGITS, _Digits);
   IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Supertrend (" + (string)InpPeriod + ", " + DoubleToString(InpTimes, 1) + ")");
   return INIT_SUCCEEDED;
  }
int OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   if(total <= InpPeriod + 1) return 0;
   static double hi[], lo[]; ArrayResize(hi, total, 5000); ArrayResize(lo, total, 5000); // the two bands, before one of them is chosen
   for(int i = prev > 1 ? prev - 1 : 0; i < total; i++)
     {
      double tr = i == 0 ? high[i] - low[i] : MathMax(high[i], close[i - 1]) - MathMin(low[i], close[i - 1]);
      fa[i] = fb[i] = up[i] = dn[i] = tu[i] = td[i] = EMPTY_VALUE; dir[i] = 0; hi[i] = lo[i] = 0;
      // Wilder: the plain average of the first candles, then each new one counts for one part
      if(i < InpPeriod - 1) { atr[i] = i == 0 ? tr : atr[i - 1] + tr; continue; }
      atr[i] = i == InpPeriod - 1 ? ((i == 0 ? 0 : atr[i - 1]) + tr) / InpPeriod : (atr[i - 1] * (InpPeriod - 1) + tr) / InpPeriod;
      double mid = (high[i] + low[i]) / 2, u = mid + InpTimes * atr[i], l = mid - InpTimes * atr[i]; bool first = i == InpPeriod - 1;
      if(!first) { if(!(l > lo[i - 1] || close[i - 1] < lo[i - 1])) l = lo[i - 1]; if(!(u < hi[i - 1] || close[i - 1] > hi[i - 1])) u = hi[i - 1]; }
      hi[i] = u; lo[i] = l;
      double was = first ? -1 : dir[i - 1]; dir[i] = first ? -1 : was < 0 ? (close[i] > u ? 1 : -1) : (close[i] < l ? -1 : 1);
      if(dir[i] > 0) up[i] = l; else dn[i] = u;
      if(!first && dir[i] != was) { if(dir[i] > 0) tu[i] = low[i]; else td[i] = high[i]; }
      else { fa[i] = (open[i] + close[i]) / 2; fb[i] = dir[i] > 0 ? l : u; }
     }
   int c = total - 2; // the last candle that has closed
   if(prev > 0 && c > InpPeriod && dir[c] != dir[c - 1] && told != time[c])
     {
      told = time[c]; string m = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + ": Supertrend turned " + (dir[c] > 0 ? "up" : "down") + " at " + DoubleToString(close[c], _Digits);
      if(InpAlert) Alert(m); if(InpPush) SendNotification(m);
     }
   return total;
  }
//+------------------------------------------------------------------+
