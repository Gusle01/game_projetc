using System;
namespace Yard
{
    public sealed class Shift
    {
        public const int Capacity = 10;
        public static readonly string[] Names = { "구리", "수정", "금" };
        static readonly int[] Prices = {50,90,225};
        public int Count {get; private set;}
        public int Value {get; private set;}
        public int Cash {get; private set;}
        public int Rank {get; private set;}
        public int Price => Rank==0 ? 220 : 650;
        public bool Maxed => Rank>=2;
        public float Radius => 1.25f + Rank*.27f;
        public float Interval => .47f - Rank*.085f;

        public static int Ore(Excavation.Cell cell,int seed)
        {
            // Guaranteed starter seam beneath the timber frame.
            if (cell.X==0 && cell.Z==3 && cell.Y>=-6) return cell.Y==-2 ? 1 : 0;
            uint h = unchecked((uint)(cell.X*73856093 ^ cell.Y*19349663 ^ cell.Z*83492791 ^ seed));
            h = unchecked((h ^ (h >> 16))*0x7feb352du);
            h = unchecked((h ^ (h >> 15))*0x846ca68bu);
            uint roll = (h ^ (h >> 16)) % 1000;
            if (roll<8-cell.Y) return 2;
            if (roll<51-cell.Y*2) return 1;
            return roll<147-cell.Y*3 ? 0 : -1;
        }

        public bool Collect(int id)
        {
            if (Count>=Capacity || id<0 || id>=Prices.Length) return false;
            Value+=Prices[id];
            Count++;
            return true;
        }

        public int Sell()
        {
            int paid=Value;
            Cash+=paid;
            Count=Value=0;
            return paid;
        }

        public bool Upgrade()
        {
            if (Maxed || Cash<Price) return false;
            Cash-=Price;
            Rank++;
            return true;
        }
    }
}
